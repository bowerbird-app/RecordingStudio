# frozen_string_literal: true

require "monitor"
require "recording_studio/version"
require "recording_studio/layout"
require "recording_studio/controller_layout"
require "recording_studio/gate_deny"
require "recording_studio/engine"
require "recording_studio/warnings"
require "recording_studio/config_load_warning"
require "recording_studio/configuration"
require "recording_studio/denial"
require "recording_studio/gates"
require "recording_studio/recording_filters"
require "recording_studio/recording_filter_kept"
require "recording_studio/counter_caches"
require "recording_studio/errors"
require "recording_studio/authorization"
require "recording_studio/metadata"
require "recording_studio/tree"
require "recording_studio/keyset_cursor"
require "recording_studio/recording_within"
require "recording_studio/delegated_type_registrar"
require "recording_studio/duplication"
require "recording_studio/identity"
require "recording_studio/translation"
require "recording_studio/labels"
require "recording_studio/recordable"
require "recording_studio/recordable_declarations"
require "recording_studio/single_children"
require "recording_studio/relationships"
require "recording_studio/locks"
require "recording_studio/event_batch"
require "recording_studio/services/base_service"

# rubocop:disable Metrics/ModuleLength, Metrics/ClassLength

module RecordingStudio
  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration) if block_given?
    end

    def register_gate(gate_name, check_name, callable = nil, priority: Gates::DEFAULT_PRIORITY, &)
      Gates.register(gate_name, check_name, callable, priority: priority, &)
    end

    def unregister_gate(gate_name, check_name)
      Gates.unregister(gate_name, check_name)
    end

    def gate_registered?(gate_name)
      Gates.registered?(gate_name)
    end

    def gate_checks(gate_name)
      Gates.checks_for(gate_name)
    end

    def check_gate(gate_name, actor:, recording: nil, **context)
      Gates.check(gate_name, actor: actor, recording: recording, **context)
    end

    def register_recording_filter(name, sql:, predicate: nil, &)
      RecordingFilters.register(name, sql:, predicate:, &)
    end

    def unregister_recording_filter(name)
      RecordingFilters.unregister(name)
    end

    def kept_sql(table = "recording_studio_recordings")
      RecordingFilters.kept_sql(table)
    end

    def registered_capabilities
      @registered_capabilities ||= {}
    end

    def synchronize_capabilities(&)
      capability_mutex.synchronize(&)
    end

    def register_capability(name, mod = nil, recording_methods: nil, source: nil, child_recordables: [])
      capability_name = normalize_capability_name(name)
      normalized_recording_methods = normalize_capability_recording_methods!(recording_methods || mod)
      normalized_source = normalize_capability_source(source)
      normalized_children = normalize_capability_child_recordables(child_recordables)
      if normalized_children.any? && normalized_source.blank?
        raise ArgumentError, "source is required when child_recordables are present"
      end

      capability_mutex.synchronize do
        merge_capability_registration!(
          capability_name,
          normalized_recording_methods,
          recording_methods: normalized_recording_methods,
          source: normalized_source,
          child_recordables: normalized_children
        )
      end
      apply_capabilities! if defined?(RecordingStudio::Recording) && normalized_recording_methods
    end

    def apply_capabilities!
      capability_mutex.synchronize do
        registered_capabilities.each_value do |registration|
          mod = registration[:recording_methods] || registration[:mod]
          next unless mod
          next if RecordingStudio::Recording.included_modules.include?(mod)

          RecordingStudio::Recording.include(mod)
        end
      end
    end

    def register_recordable_type(name)
      type_name = recordable_type_name(name)
      raise ArgumentError, "recordable type is required" if type_name.blank?

      configuration.recordable_types = (configuration.recordable_types + [type_name]).uniq
      RecordingStudio::DelegatedTypeRegistrar.apply!
    end

    def recordable_type_name(recordable_or_type)
      RecordingStudio::Identity.type_name_for(recordable_or_type)
    end

    def resolve_recordable_type(recordable_or_type)
      RecordingStudio::Identity.resolve_type(recordable_or_type)
    end

    def recordable_identifier(recordable)
      RecordingStudio::Identity.identifier_for(recordable)
    end

    def recordable_global_id(recordable)
      RecordingStudio::Identity.global_id_for(recordable)
    end

    def recordable_name(recordable)
      RecordingStudio::Labels.name_for(recordable)
    end

    def recordable_type_label(recordable_or_type)
      RecordingStudio::Labels.type_label_for(recordable_or_type)
    end

    def recordable_type_plural_label(recordable_or_type)
      RecordingStudio::Labels.type_plural_label_for(recordable_or_type)
    end

    def recordable_declaration_for(recordable_or_type)
      RecordingStudio::RecordableDeclarations.declaration_for(recordable_or_type)
    end

    def recordable_declaration_defined?(recordable_or_type)
      RecordingStudio::RecordableDeclarations.declaration_defined?(recordable_or_type)
    end

    def recordable_declarations
      RecordingStudio::RecordableDeclarations.ensure_loaded!
      RecordingStudio::RecordableDeclarations.declarations.dup
    end

    def declare_single_child(child_type, under:, key:)
      RecordingStudio::SingleChildren.declare(child_type, under: under, key: key)
    end

    def remove_single_child(key)
      RecordingStudio::SingleChildren.remove(key)
    end

    def single_child?(child_type, under:)
      RecordingStudio::SingleChildren.applies?(child_type, under)
    end

    def single_child_index_types
      RecordingStudio::SingleChildren.index_types
    end

    def validate_recordable_declarations! # rubocop:disable Naming/PredicateMethod
      RecordingStudio::RecordableDeclarations.enforce_configuration!
      true
    end

    def declared_parent_types_for(recordable_or_type)
      RecordingStudio::RecordableDeclarations.declared_parent_types_for(recordable_or_type)
    end

    def declared_allowed_parent_types_for(recordable_or_type)
      declared_parent_types_for(recordable_or_type)
    end

    def allowed_parent_types_for(recordable_or_type)
      RecordingStudio::RecordableDeclarations.allowed_parent_types_for(recordable_or_type)
    end

    def capability_child_recordables_for(capability)
      capability_name = normalize_capability_name(capability)
      capability_mutex.synchronize do
        registered_capabilities.fetch(capability_name, {}).fetch(:child_recordables, []).dup.freeze
      end
    end

    def capability_parent_types_for(recordable_or_type)
      type_name = recordable_type_name(recordable_or_type)
      return [].freeze if type_name.blank?

      configuration.capability_parent_types_for(type_name).reject do |parent_type_name|
        shared_root_type?(parent_type_name)
      end.freeze
    end

    def capability_allowed_parent_types_for(recordable_or_type)
      capability_parent_types_for(recordable_or_type)
    end

    def recordable_parent_allowances_for(recordable_or_type)
      type_name = recordable_type_name(recordable_or_type)
      return {}.freeze if type_name.blank?

      capability_mutex.synchronize do
        allowances_by_source = registered_capabilities.each_with_object({}) do |(capability_name, registration), result|
          next unless Array(registration[:child_recordables]).include?(type_name)

          source = registration[:source]
          next if source.blank?

          result[source] ||= Set.new
          enabled_parents = configuration.enabled_recordable_types_for(capability_name)
          result[source].merge(enabled_parents.reject { |parent_type_name| shared_root_type?(parent_type_name) })
        end

        allowances_by_source.transform_values { |parents| parents.to_a.sort.freeze }.freeze
      end
    end

    def child_recordable_types_for(recordable_or_type)
      return [].freeze if shared_root_type?(recordable_or_type)

      configuration.child_recordable_types_for(recordable_or_type)
    end

    def parent_capabilities_for(child_type:, parent_recording: nil, parent_type: nil)
      resolved_parent_type = parent_type || parent_recording&.recordable_type
      return [].freeze if shared_root_type?(resolved_parent_type)

      configuration.parent_capabilities_for(child_type: child_type, parent_type: resolved_parent_type)
    end

    def root_allowed?(recordable_or_type)
      RecordingStudio::RecordableDeclarations.root_allowed?(recordable_or_type)
    end

    def root_recordable_type?(recordable_or_type)
      root_allowed?(recordable_or_type)
    end

    def root_recordable_types
      RecordingStudio::RecordableDeclarations.root_recordable_types
    end

    def root_recordable_declarations
      RecordingStudio::RecordableDeclarations.declarations_for_configured_types.select(&:root?)
    end

    def shared_root_type?(recordable_or_type)
      RecordingStudio::RecordableDeclarations.shared_root_type?(recordable_or_type)
    end

    def shared_root_types
      RecordingStudio::RecordableDeclarations.shared_root_types
    end

    def shared_root_declarations
      RecordingStudio::RecordableDeclarations.shared_root_declarations
    end

    def shared_root?(recording)
      RecordingStudio::Relationships.shared_root?(recording)
    end

    def shared_root_tree?(recording)
      RecordingStudio::Relationships.shared_root_tree?(recording)
    end

    def parent_allowed?(child_type:, parent_recording:)
      RecordingStudio::RecordableDeclarations.parent_allowed?(
        child_type: child_type,
        parent_recording: parent_recording
      )
    end

    def assert_root_allowed!(recordable_or_type)
      RecordingStudio::RecordableDeclarations.assert_root_allowed!(recordable_or_type)
    end

    def assert_parent_allowed!(child_type:, parent_recording:)
      RecordingStudio::RecordableDeclarations.assert_parent_allowed!(
        child_type: child_type,
        parent_recording: parent_recording
      )
    end

    def root_recording_for(recordable)
      assert_root_recordable!(recordable)
      find_root_recording(recordable)
    end

    def create_root_recording!(recordable, actor: nil, impersonator: nil, metadata: {})
      assert_root_recordable!(recordable)
      existing = find_root_recording(recordable)
      return existing if existing

      commit_record!(
        action: "created",
        recordable: recordable,
        recording: nil,
        root_recording: nil,
        parent_recording: nil,
        actor: actor,
        impersonator: impersonator,
        metadata: metadata,
        occurred_at: Time.current,
        idempotency_key: nil,
        creating_root: true
      )
    end

    def root_recording_or_self(recording)
      RecordingStudio::Relationships.root_recording_or_self(recording)
    end

    def root_recording_id_for(recording)
      RecordingStudio::Relationships.root_recording_id_for(recording)
    end

    def root_recording?(recording)
      RecordingStudio::Relationships.root_recording?(recording)
    end

    def assert_recording_belongs_to_root!(root_recording, recording, **)
      RecordingStudio::Relationships.assert_recording_belongs_to_root!(root_recording, recording, **)
    end

    def assert_root_recording!(recording, **)
      RecordingStudio::Relationships.assert_root_recording!(recording, **)
    end

    def assert_parent_recording_belongs_to_root!(parent_recording, root_recording, **)
      RecordingStudio::Relationships.assert_parent_recording_belongs_to_root!(
        parent_recording,
        root_recording,
        **
      )
    end

    def assert_valid_revert_target!(recording, to_recordable)
      raise ArgumentError, "recording is required" if recording.nil?
      raise ArgumentError, "to_recordable is required" if to_recordable.nil?

      unless to_recordable.respond_to?(:persisted?) && to_recordable.persisted?
        raise RecordingStudio::InvalidRevertTarget, "to_recordable must be persisted"
      end

      expected_type = recording.recordable_type
      actual_type = to_recordable.class.base_class.name
      if expected_type.present? && actual_type != expected_type
        raise RecordingStudio::InvalidRevertTarget,
              "to_recordable type must remain #{expected_type}"
      end

      return if recording_history_includes_recordable?(recording, to_recordable)

      raise RecordingStudio::InvalidRevertTarget,
            "to_recordable must appear in the recording's event history"
    end

    def update_polymorphic_counter(recordable_or_type, recordable_id, column, delta)
      RecordingStudio::CounterCaches.change_polymorphic_counter(recordable_or_type, recordable_id, column, delta)
    end

    def dup_strategy_for(recordable_or_type)
      configuration.recordable_dup_strategy_for(recordable_or_type)
    end

    def duplicate_recordable(recordable)
      RecordingStudio::Duplication.duplicate_recordable(recordable)
    end

    def enable_capability(capability, on:)
      capability_name = normalize_capability_name(capability)
      type_name = recordable_type_name(on)
      raise ArgumentError, "recordable type is required" if type_name.blank?

      capability_mutex.synchronize do
        configuration.enable_capability(capability_name, on: type_name)
      end
    end

    def capability_enabled?(capability, **kwargs)
      resolved_type = kwargs.fetch(:for)
      configuration.capability_enabled?(capability, for_type: resolved_type)
    end

    def capabilities_for(recordable_or_type)
      configuration.capabilities_for(recordable_or_type)
    end

    def set_capability_options(capability, on:, **)
      configuration.set_capability_options(capability, on: on, **)
    end

    def capability_options(capability, **kwargs)
      resolved_type = kwargs[:for] || kwargs[:for_type]
      configuration.capability_options(capability, for_type: resolved_type)
    end

    def lock_for_move!(recording, to_parent:, to_root:)
      RecordingStudio::Locks.lock_for_move!(recording, to_parent: to_parent, to_root: to_root)
    end

    def record_events!(entries)
      RecordingStudio::EventBatch.record!(entries)
    end

    def record!(action:, recordable:, recording: nil, root_recording: nil, actor: nil, impersonator: nil,
                metadata: {}, occurred_at: Time.current, idempotency_key: nil, parent_recording: nil)
      commit_record!(
        action: action,
        recordable: recordable,
        recording: recording,
        root_recording: root_recording,
        actor: actor,
        impersonator: impersonator,
        metadata: metadata,
        occurred_at: occurred_at,
        idempotency_key: idempotency_key,
        parent_recording: parent_recording,
        creating_root: false
      )
    end

    private

    def capability_mutex
      @capability_mutex ||= Monitor.new
    end

    def assert_root_recordable!(recordable)
      raise ArgumentError, "recordable is required" if recordable.nil?

      unless recordable.respond_to?(:persisted?) && recordable.persisted?
        raise ArgumentError, "recordable must be persisted"
      end

      assert_root_allowed!(recordable)
    end

    def find_root_recording(recordable)
      RecordingStudio::Recording.unscoped.find_by(recordable: recordable, parent_recording_id: nil)
    end

    def find_root_recording!(recordable)
      RecordingStudio::Recording.unscoped.find_by!(recordable: recordable, parent_recording_id: nil)
    end

    def commit_record!(action:, recordable:, recording:, root_recording:, actor:, impersonator:, metadata:,
                       occurred_at:, idempotency_key:, parent_recording:, creating_root:)
      RecordingStudio::DelegatedTypeRegistrar.apply!
      raise ArgumentError, "root_recording is required" if !creating_root && root_recording.nil? && recording.nil?

      resolved_actor = RecordingStudio::Authorization.assert_actor!(actor || configuration.actor&.call)
      resolved_impersonator = impersonator || configuration.impersonator&.call
      metadata = RecordingStudio::Metadata.normalize(metadata)
      idempotency_key = idempotency_key.presence

      RecordingStudio::Recording.transaction do
        unless creating_root
          if recording
            recording = reload_recording_for_hierarchy!(recording, :recording, mode: "FOR UPDATE")
          elsif parent_recording
            # FOR UPDATE when this child is single under the parent. Otherwise FOR SHARE.
            # The root row stays unlocked either way.
            parent_recording = reload_recording_for_hierarchy!(
              parent_recording,
              :parent_recording,
              mode: RecordingStudio::SingleChildren.lock_mode(recordable, parent_recording)
            )
          end

          root_recording ||= root_recording_or_self(recording)
          raise ArgumentError, "root_recording is required" if root_recording.nil?

          root_recording = reload_recording_for_hierarchy!(root_recording, :root_recording, mode: nil)
          if recording && parent_recording
            parent_recording = reload_recording_for_hierarchy!(parent_recording, :parent_recording, mode: nil)
          end

          assert_root_recording!(root_recording)

          assert_recording_belongs_to_root!(
            root_recording,
            recording,
            message: "recording must belong to the provided root_recording"
          )

          assert_parent_recording_belongs_to_root!(parent_recording, root_recording)
        end

        write_context = {
          action: action,
          recordable: recordable,
          recording: creating_root ? nil : recording,
          root_recording: creating_root ? nil : root_recording,
          parent_recording: creating_root ? nil : parent_recording,
          actor: resolved_actor,
          impersonator: resolved_impersonator,
          metadata: metadata
        }
        RecordingStudio::Authorization.authorize_write!(**write_context)
        RecordingStudio::Hooks.run(:before_record, **write_context)

        unless creating_root
          existing_event = find_idempotent_event(recording, idempotency_key)
          return handle_idempotency(existing_event) if existing_event
        end

        previous_recordable = nil
        if creating_root
          recording = insert_root_recording!(recordable)
          next find_root_recording!(recordable) if recording.nil?
        else
          unless recording
            if parent_recording.nil?
              assert_root_allowed!(recordable.class.name)
              raise RecordingStudio::OrphanRecording,
                    "#{recordable.class.name} cannot be recorded under an existing root without a parent; " \
                    "use create_root_recording! to create root recordings"
            else
              assert_parent_allowed!(child_type: recordable.class.name, parent_recording: parent_recording)
              RecordingStudio::SingleChildren.assert_available!(recordable, parent_recording)
            end
          end

          recordable.save! unless recordable.persisted?
          if recording
            previous_recordable = recording.recordable
            if previous_recordable && previous_recordable.class.name != recordable.class.name
              raise ArgumentError, "recordable type must remain #{previous_recordable.class.name}"
            end

            recording.update!(recordable: recordable) if recordable != previous_recordable
          else
            recording = RecordingStudio::Recording.create!(
              root_recording: root_recording,
              recordable: recordable,
              parent_recording: parent_recording
            )
          end
        end

        event = begin
          recording.events.create!(
            action: action,
            recordable: recordable,
            previous_recordable: previous_recordable,
            actor: resolved_actor,
            impersonator: resolved_impersonator,
            occurred_at: occurred_at,
            metadata: metadata,
            idempotency_key: idempotency_key,
            root_recording_id: recording.root_recording_id
          )
        rescue ActiveRecord::RecordNotUnique
          existing = find_idempotent_event(recording, idempotency_key)
          raise unless existing

          next handle_idempotency(existing)
        end

        instrument_event(event)
        RecordingStudio::Hooks.run(:after_record, event)
        creating_root ? recording : event
      end
    end

    def insert_root_recording!(recordable)
      RecordingStudio::Recording.transaction(requires_new: true) do
        RecordingStudio::Recording.create!(recordable: recordable, parent_recording_id: nil)
      end
    rescue ActiveRecord::RecordNotUnique
      nil
    end

    def merge_capability_registration!(capability_name, mod, recording_methods:, source:, child_recordables:)
      existing = registered_capabilities[capability_name]

      unless existing
        return registered_capabilities[capability_name] = {
          mod: mod,
          recording_methods: recording_methods,
          source: source,
          child_recordables: child_recordables.freeze
        }
      end

      existing_source = existing[:source]
      if existing_source.present? && source.present? && existing_source != source
        raise ArgumentError,
              "capability #{capability_name.inspect} is already registered by #{existing_source.inspect}"
      end

      merged_children = (Array(existing[:child_recordables]) + child_recordables).uniq.sort.freeze
      existing[:mod] = mod if mod
      existing[:recording_methods] = recording_methods if recording_methods
      existing[:source] = source if existing_source.blank? && source.present?
      existing[:child_recordables] = merged_children
      existing
    end

    def normalize_capability_name(name)
      value = name.to_s.strip
      raise ArgumentError, "capability is required" if value.blank?

      value.to_sym
    end

    def normalize_capability_recording_methods!(mod)
      return if mod.nil?

      raise ArgumentError, "recording_methods must be a module" unless mod.is_a?(Module)

      mod
    end

    def normalize_capability_source(source)
      source.to_s.strip.presence
    end

    def normalize_capability_child_recordables(child_recordables)
      Array(child_recordables).map do |child|
        type_name = RecordingStudio::Identity.type_name_for(child)
        if type_name.blank?
          raise RecordingStudio::InvalidRecordableDeclaration, "child_recordables cannot include blank values"
        end

        type_name
      end.uniq.sort.freeze
    end

    def find_idempotent_event(recording, idempotency_key)
      return unless recording&.persisted? && idempotency_key

      recording.events.find_by(idempotency_key: idempotency_key)
    end

    def recording_history_includes_recordable?(recording, to_recordable)
      type_name = to_recordable.class.base_class.name
      recordable_id = to_recordable.id

      return true if recording.recordable_type == type_name && recording.recordable_id == recordable_id

      recording.events.unscope(:order).where(
        "(recordable_type = :type AND recordable_id = :id) OR " \
        "(previous_recordable_type = :type AND previous_recordable_id = :id)",
        type: type_name,
        id: recordable_id
      ).exists?
    end

    def reload_recording_for_hierarchy!(recording, name, mode:)
      RecordingStudio::Locks.lock_recording!(recording, name, mode: mode)
    end

    def handle_idempotency(event)
      return unless event

      case configuration.idempotency_mode.to_sym
      when :raise
        masked_key = event.idempotency_key.to_s
        masked_key = masked_key.length <= 4 ? "****" : "****#{masked_key[-4, 4]}"
        raise IdempotencyError, "Event already exists for idempotency key (masked): #{masked_key}"
      else
        event
      end
    end

    def instrument_event(event)
      return unless configuration.event_notifications_enabled

      ActiveSupport::Notifications.instrument(
        "recordings.event_created",
        schema_version: 1,
        event_id: event.id,
        recording_id: event.recording_id,
        root_recording_id: event.root_recording_id,
        action: event.action,
        recordable_type: event.recordable_type,
        recordable_id: event.recordable_id,
        previous_recordable_type: event.previous_recordable_type,
        previous_recordable_id: event.previous_recordable_id,
        actor_type: event.actor_type,
        actor_id: event.actor_id,
        impersonator_type: event.impersonator_type,
        impersonator_id: event.impersonator_id,
        occurred_at: event.occurred_at,
        metadata: (event.metadata || {}).deep_dup.deep_stringify_keys.freeze
      )
    end
  end
end

require "recording_studio/capability"
require "recording_studio/capabilities"
# rubocop:enable Metrics/ModuleLength, Metrics/ClassLength
