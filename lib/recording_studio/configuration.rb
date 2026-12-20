# frozen_string_literal: true

require_relative "hooks"
require_relative "layout"

module RecordingStudio
  class Configuration
    REMOVED_CONFIGURATION_KEYS = %w[features].freeze
    DEFAULT_MAX_METADATA_BYTES = 16_384
    LAYOUT_FLASH_STYLES = %i[toast inline].freeze
    LAYOUT_PAGE_TRANSITIONS = %i[none clear].freeze
    GATE_DENY_DISPLAYS = %i[auto page].freeze

    attr_accessor(
      :actor,
      :impersonator,
      :event_notifications_enabled,
      :idempotency_mode,
      :recordable_dup_strategy,
      :app_name,
      :default_background_image
    )
    attr_reader :recordable_types,
                :hooks,
                :layout,
                :recordable_dup_strategies,
                :require_recordable_declarations,
                :authorize_write,
                :require_actor,
                :allow_unauthorized_writes,
                :max_metadata_bytes,
                :allow_unsafe_recordable_queries,
                :configured_type_names,
                :gate_overrides,
                :layout_flash_style,
                :layout_page_transition,
                :layout_page_transition_loader,
                :gate_deny_display

    def initialize # rubocop:disable Metrics/AbcSize
      @recordable_types = []
      @configured_type_names = [].freeze
      @capabilities = {}
      @capability_options = {}
      @actor = -> { defined?(Current) ? Current.actor : nil }
      @impersonator = -> { defined?(Current) ? Current.impersonator : nil }
      @event_notifications_enabled = true
      @idempotency_mode = :return_existing
      @recordable_dup_strategy = :dup
      @require_recordable_declarations = true
      @require_actor = false
      @allow_unauthorized_writes = false
      @authorize_write = nil
      @max_metadata_bytes = DEFAULT_MAX_METADATA_BYTES
      @allow_unsafe_recordable_queries = false
      @recordable_dup_strategies = {}
      @hooks = Hooks.new
      @gate_overrides = {}.freeze
      @app_name = "RecordingStudio"
      @layout = nil
      @layout_flash_style = :toast
      @layout_page_transition = :none
      @layout_page_transition_loader = false
      @gate_deny_display = :auto
      @default_background_image = RecordingStudio::DEFAULT_BACKGROUND_IMAGE
    end

    def gate_deny_display=(value)
      display = value.to_s.strip.to_sym
      raise ArgumentError, "gate_deny_display must be :auto or :page" unless GATE_DENY_DISPLAYS.include?(display)

      @gate_deny_display = display
    end

    def layout_flash_style=(value)
      style = value.to_s.strip.to_sym
      raise ArgumentError, "layout_flash_style must be :toast or :inline" unless LAYOUT_FLASH_STYLES.include?(style)

      @layout_flash_style = style
    end

    def layout_page_transition=(value)
      transition = value.to_s.strip.to_sym
      unless LAYOUT_PAGE_TRANSITIONS.include?(transition)
        raise ArgumentError, "layout_page_transition must be :none or :clear"
      end

      @layout_page_transition = transition
    end

    def layout_page_transition_loader=(value)
      raise ArgumentError, "layout_page_transition_loader must be true or false" unless [true, false].include?(value)

      @layout_page_transition_loader = value
    end

    def layout=(value)
      @layout = RecordingStudio::Layout.accept(value)
    end

    def resolved_layout(controller:, default: RecordingStudio::DEFAULT_LAYOUT)
      resolved = RecordingStudio::Layout.resolve(layout, controller: controller)
      resolved.nil? ? default : resolved
    end

    def recordable_types=(types)
      @recordable_types = Array(types).map { |type| type.is_a?(Class) ? type.name : type.to_s }.uniq
      @configured_type_names = @recordable_types.filter_map(&:presence).uniq.freeze
    end

    def require_recordable_declarations=(value)
      raise ArgumentError, "require_recordable_declarations must be true or false" unless [true, false].include?(value)

      @require_recordable_declarations = value
    end

    def require_actor=(value)
      raise ArgumentError, "require_actor must be true or false" unless [true, false].include?(value)

      @require_actor = value
    end

    def allow_unauthorized_writes=(value)
      raise ArgumentError, "allow_unauthorized_writes must be true or false" unless [true, false].include?(value)

      @allow_unauthorized_writes = value
    end

    def allow_unsafe_recordable_queries=(value)
      raise ArgumentError, "allow_unsafe_recordable_queries must be true or false" unless [true, false].include?(value)

      @allow_unsafe_recordable_queries = value
    end

    def max_metadata_bytes=(value)
      bytes = Integer(value)
      raise ArgumentError, "max_metadata_bytes must be positive" unless bytes.positive?

      @max_metadata_bytes = bytes
    end

    def gate_overrides=(value)
      @gate_overrides = RecordingStudio::GateOverrides.normalize(value)
    end

    def authorize_write=(value)
      if value.nil?
        @authorize_write = nil
        return
      end

      raise ArgumentError, "authorize_write must respond to call" unless value.respond_to?(:call)

      @authorize_write = value
    end

    def enable_capability(capability, on:)
      type_name = on.is_a?(Class) ? on.name : on.to_s
      RecordingStudio.synchronize_capabilities do
        @capabilities[type_name] ||= Set.new
        @capabilities[type_name].add(capability.to_sym)
      end
    end

    def enabled_recordable_types_for(capability)
      RecordingStudio::RecordableDeclarations.ensure_loaded!
      capability_name = capability.to_sym
      RecordingStudio.synchronize_capabilities do
        @capabilities.each_with_object([]) do |(type_name, capabilities), types|
          types << type_name if capabilities.include?(capability_name)
        end.sort
      end
    end

    def capability_enabled?(capability, for_type:)
      type_name = for_type.is_a?(Class) ? for_type.name : for_type.to_s
      RecordingStudio.synchronize_capabilities do
        @capabilities[type_name]&.include?(capability.to_sym) || false
      end
    end

    def capabilities_for(recordable_or_type)
      type_name = recordable_or_type.is_a?(Class) ? recordable_or_type.name : recordable_or_type.to_s
      RecordingStudio.synchronize_capabilities do
        @capabilities.fetch(type_name, Set.new).to_a.sort
      end
    end

    def set_capability_options(capability, on:, **options)
      type_name = on.is_a?(Class) ? on.name : on.to_s
      RecordingStudio.synchronize_capabilities do
        @capability_options[[capability.to_sym, type_name]] = options
      end
    end

    def capability_options(capability, for_type:)
      type_name = for_type.is_a?(Class) ? for_type.name : for_type.to_s
      RecordingStudio.synchronize_capabilities do
        @capability_options[[capability.to_sym, type_name]]
      end
    end

    def capability_parent_types_for(recordable_or_type)
      child_type_name = RecordingStudio.recordable_type_name(recordable_or_type)
      return [] if child_type_name.blank?

      RecordingStudio.synchronize_capabilities do
        @capabilities.each_with_object(Set.new) do |(parent_type_name, capabilities), parent_types|
          next unless capability_enabled_for_child_type?(capabilities, child_type_name)

          parent_types << parent_type_name
        end.to_a.sort
      end
    end

    def child_recordable_types_for(recordable_or_type)
      parent_type_name = RecordingStudio.recordable_type_name(recordable_or_type)
      return [] if parent_type_name.blank?

      RecordingStudio.synchronize_capabilities do
        @capabilities.fetch(parent_type_name, Set.new).each_with_object(Set.new) do |capability_name, child_types|
          child_types.merge(capability_registration_child_recordables(capability_name))
        end.to_a.sort
      end
    end

    def parent_capabilities_for(child_type:, parent_type:)
      child_type_name = RecordingStudio.recordable_type_name(child_type)
      resolved_parent_type_name = RecordingStudio.recordable_type_name(parent_type)
      return [] if child_type_name.blank? || resolved_parent_type_name.blank?

      RecordingStudio.synchronize_capabilities do
        @capabilities.fetch(resolved_parent_type_name, Set.new).select do |capability_name|
          capability_registration_includes_child?(capability_name, child_type_name)
        end.to_a.sort
      end
    end

    def to_h
      {
        recordable_types: recordable_types,
        event_notifications_enabled: event_notifications_enabled,
        idempotency_mode: idempotency_mode,
        require_recordable_declarations: require_recordable_declarations,
        require_actor: require_actor,
        allow_unauthorized_writes: allow_unauthorized_writes,
        max_metadata_bytes: max_metadata_bytes,
        allow_unsafe_recordable_queries: allow_unsafe_recordable_queries,
        authorize_write_configured: !authorize_write.nil?,
        recordable_dup_strategy: recordable_dup_strategy,
        recordable_dup_strategies: recordable_dup_strategies.keys.sort,
        hooks_registered: hooks.registered_counts,
        gate_overrides: @gate_overrides
      }
    end

    def register_recordable_dup_strategy(type, callable = nil, &block)
      strategy = callable || block
      raise ArgumentError, "duplication strategy must respond to call" unless strategy.respond_to?(:call)

      type_name = RecordingStudio::Identity.type_name_for(type)
      raise ArgumentError, "recordable type is required" if type_name.blank?

      @recordable_dup_strategies[type_name] = strategy
    end

    def recordable_dup_strategy_for(recordable_or_type)
      type_name = RecordingStudio::Identity.type_name_for(recordable_or_type)
      return recordable_dup_strategy if type_name.blank?

      @recordable_dup_strategies[type_name] || recordable_dup_strategy
    end

    def merge!(hash)
      return unless hash.respond_to?(:each)

      hash.each do |k, v|
        key = k.to_s
        if key == "instrumentation_enabled"
          RecordingStudio::Warnings.warn(
            "[RecordingStudio] 'instrumentation_enabled' was removed. Use 'event_notifications_enabled'."
          )
          next
        end
        if REMOVED_CONFIGURATION_KEYS.include?(key)
          warn_removed_configuration_key!(key)
          next
        end

        setter = "#{key}="
        public_send(setter, v) if respond_to?(setter)
      end
    end

    private

    def capability_enabled_for_child_type?(capabilities, child_type_name)
      capabilities.any? do |capability_name|
        capability_registration_includes_child?(capability_name, child_type_name)
      end
    end

    def capability_registration_includes_child?(capability_name, child_type_name)
      capability_registration_child_recordables(capability_name).include?(child_type_name)
    end

    def capability_registration_child_recordables(capability_name)
      registration = RecordingStudio.registered_capabilities[capability_name]
      return [] if registration.blank? || registration[:source].blank?

      Array(registration[:child_recordables])
    end

    def warn_removed_configuration_key!(key)
      RecordingStudio::Warnings.warn(
        "[RecordingStudio] '#{key}' configuration has been removed from core. " \
        "Move access/device-session configuration to the extracted addon gem."
      )
    end
  end
end
