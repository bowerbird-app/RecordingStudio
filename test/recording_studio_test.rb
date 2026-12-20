# frozen_string_literal: true

require "test_helper"

class RecordingStudioTest < Minitest::Test
  def setup
    @original_app_name = RecordingStudio.configuration.app_name
    RecordingStudio.configuration.app_name = "RecordingStudio"
    @original_registered_capabilities = RecordingStudio.registered_capabilities.transform_values(&:dup)
    @original_capabilities =
      RecordingStudio.configuration.instance_variable_get(:@capabilities).transform_values(&:dup)
    @original_capability_options = RecordingStudio.configuration.instance_variable_get(:@capability_options).dup
    RecordingStudio.instance_variable_set(:@registered_capabilities, {})
    RecordingStudio.configuration.instance_variable_set(:@capabilities, {})
    RecordingStudio.configuration.instance_variable_set(:@capability_options, {})
  end

  def teardown
    RecordingStudio.configuration.app_name = @original_app_name
    RecordingStudio.instance_variable_set(:@registered_capabilities, @original_registered_capabilities)
    RecordingStudio.configuration.instance_variable_set(:@capabilities, @original_capabilities)
    RecordingStudio.configuration.instance_variable_set(:@capability_options, @original_capability_options)
  end

  def test_version_exists
    assert_not_nil ::RecordingStudio::VERSION
  end

  def test_engine_exists
    assert_kind_of Class, ::RecordingStudio::Engine
  end

  def test_app_name_configuration_default
    assert_equal "RecordingStudio", RecordingStudio.configuration.app_name
  end

  def test_gate_deny_display_defaults_to_auto_and_rejects_unknown_values
    configuration = RecordingStudio::Configuration.new

    assert_equal :auto, configuration.gate_deny_display

    configuration.gate_deny_display = " page "
    assert_equal :page, configuration.gate_deny_display

    configuration.merge!("gate_deny_display" => "auto")
    assert_equal :auto, configuration.gate_deny_display

    error = assert_raises(ArgumentError) { configuration.gate_deny_display = :banner }
    assert_match(/:auto or :page/, error.message)
    assert_equal :auto, configuration.gate_deny_display
  end

  def test_layout_flash_style_defaults_to_toast_and_rejects_unknown_values
    configuration = RecordingStudio::Configuration.new

    assert_equal :toast, configuration.layout_flash_style
    assert_equal :toast, RecordingStudio.configuration.layout_flash_style

    configuration.layout_flash_style = " inline "
    assert_equal :inline, configuration.layout_flash_style

    configuration.merge!("layout_flash_style" => "toast")
    assert_equal :toast, configuration.layout_flash_style

    error = assert_raises(ArgumentError) { configuration.layout_flash_style = :banner }
    assert_match(/:toast or :inline/, error.message)
    assert_equal :toast, configuration.layout_flash_style
  end

  def test_layout_page_transition_defaults_to_none_and_rejects_unknown_values
    configuration = RecordingStudio::Configuration.new

    assert_equal :none, configuration.layout_page_transition
    assert_equal :none, RecordingStudio.configuration.layout_page_transition

    configuration.layout_page_transition = :clear
    assert_equal :clear, configuration.layout_page_transition

    configuration.layout_page_transition = "clear"
    assert_equal :clear, configuration.layout_page_transition

    configuration.layout_page_transition = " none "
    assert_equal :none, configuration.layout_page_transition

    configuration.merge!("layout_page_transition" => "clear")
    assert_equal :clear, configuration.layout_page_transition

    error = assert_raises(ArgumentError) { configuration.layout_page_transition = :banner }
    assert_equal "layout_page_transition must be :none or :clear", error.message
    assert_equal :clear, configuration.layout_page_transition
  end

  def test_layout_page_transition_loader_defaults_to_false_and_rejects_unknown_values
    configuration = RecordingStudio::Configuration.new

    assert_equal false, configuration.layout_page_transition_loader
    assert_equal false, RecordingStudio.configuration.layout_page_transition_loader

    configuration.layout_page_transition_loader = true
    assert_equal true, configuration.layout_page_transition_loader

    configuration.layout_page_transition_loader = false
    assert_equal false, configuration.layout_page_transition_loader

    configuration.merge!("layout_page_transition_loader" => true)
    assert_equal true, configuration.layout_page_transition_loader

    configuration.merge!(layout_page_transition_loader: false)
    assert_equal false, configuration.layout_page_transition_loader

    error = assert_raises(ArgumentError) { configuration.layout_page_transition_loader = "true" }
    assert_equal "layout_page_transition_loader must be true or false", error.message
    assert_equal false, configuration.layout_page_transition_loader

    error = assert_raises(ArgumentError) { configuration.layout_page_transition_loader = nil }
    assert_equal "layout_page_transition_loader must be true or false", error.message
    assert_equal false, configuration.layout_page_transition_loader
  end

  def test_layout_configuration_rejects_a_blank_name_and_a_non_callable
    assert_nil RecordingStudio.configuration.layout

    assert_raises(ArgumentError) { RecordingStudio.configuration.layout = "" }
    assert_raises(ArgumentError) { RecordingStudio.configuration.layout = 1 }
    positional = ->(controller) { controller.class.name }
    error = assert_raises(ArgumentError) { RecordingStudio.configuration.layout = positional }
    assert_match(/controller:/, error.message)
    assert_nil RecordingStudio.configuration.layout

    RecordingStudio.configuration.layout = false
    assert_equal false, RecordingStudio.configuration.layout
  ensure
    RecordingStudio.configuration.layout = nil
  end

  def test_resolved_layout_uses_the_default_a_string_or_a_callable
    controller = Object.new
    configuration = RecordingStudio.configuration

    assert_equal RecordingStudio::DEFAULT_LAYOUT, configuration.resolved_layout(controller: controller)
    assert_equal "application", configuration.resolved_layout(controller: controller, default: "application")

    configuration.layout = "host_pages"
    resolved = configuration.resolved_layout(controller: controller, default: "application")
    assert_equal "host_pages", resolved

    configuration.layout = ->(controller:) { controller.object_id.to_s }
    resolved = configuration.resolved_layout(controller: controller, default: "application")
    assert_equal controller.object_id.to_s, resolved

    configuration.layout = ->(controller:) { controller && nil }
    assert_equal "application", configuration.resolved_layout(controller: controller, default: "application")

    configuration.layout = ->(controller:) { controller && false }
    assert_equal false, configuration.resolved_layout(controller: controller, default: "application")

    error = assert_raises(ArgumentError) { configuration.resolved_layout(controller, default: "application") }
    assert_match(/controller/, error.message)
  ensure
    RecordingStudio.configuration.layout = nil
  end

  def test_app_name_configuration_configured
    original = RecordingStudio.configuration.app_name
    RecordingStudio.configure { |c| c.app_name = "My Custom App" }
    assert_equal "My Custom App", RecordingStudio.configuration.app_name
  ensure
    RecordingStudio.configuration.app_name = original
  end

  def test_register_capability_applies_capability_without_manual_apply
    capability_module = Module.new do
      def capability_auto_apply_probe_value
        :ok
      end
    end

    RecordingStudio.register_capability(:auto_apply_probe, capability_module)
    RecordingStudio.register_capability(:auto_apply_probe, capability_module)

    assert_includes RecordingStudio::Recording.included_modules, capability_module
    assert RecordingStudio::Recording.new.respond_to?(:capability_auto_apply_probe_value)
    included_count = RecordingStudio::Recording.included_modules.count { |mod| mod == capability_module }
    assert_equal 1, included_count
    registration = RecordingStudio.registered_capabilities.fetch(:auto_apply_probe)

    assert_equal capability_module, registration.fetch(:mod)
    assert_equal capability_module, registration.fetch(:recording_methods)
    assert_nil registration.fetch(:source)
    assert_equal [], registration.fetch(:child_recordables)
  end

  def test_register_capability_allows_child_recordables_without_recording_methods
    RecordingStudio.register_capability(
      :commentable_probe,
      source: "recording_studio_test_probe",
      child_recordables: "RecordingStudioComment"
    )

    registration = RecordingStudio.registered_capabilities.fetch(:commentable_probe)

    assert_nil registration[:mod]
    assert_nil registration[:recording_methods]
    assert_equal "recording_studio_test_probe", registration[:source]
    assert_equal ["RecordingStudioComment"], registration[:child_recordables]
  end

  def test_register_capability_refreshes_recording_methods_for_same_source
    first_module = Module.new
    second_module = Module.new do
      def capability_refresh_probe_value
        :refreshed
      end
    end

    RecordingStudio.register_capability(:refresh_probe, first_module, source: "recording_studio_test_probe")
    RecordingStudio.register_capability(:refresh_probe, second_module, source: "recording_studio_test_probe")

    registration = RecordingStudio.registered_capabilities.fetch(:refresh_probe)
    assert_equal second_module, registration.fetch(:mod)
    assert_equal second_module, registration.fetch(:recording_methods)
    assert RecordingStudio::Recording.included_modules.include?(second_module)
    assert_equal :refreshed, RecordingStudio::Recording.new.capability_refresh_probe_value
  end

  def test_register_capability_accepts_recording_methods_keyword
    capability_module = Module.new

    RecordingStudio.register_capability(
      :keyword_probe,
      recording_methods: capability_module,
      source: "recording_studio_test_probe"
    )

    registration = RecordingStudio.registered_capabilities.fetch(:keyword_probe)
    assert_equal capability_module, registration.fetch(:recording_methods)
    assert_equal "recording_studio_test_probe", registration.fetch(:source)
  end

  def test_capability_parent_types_follow_enablement_after_registration
    RecordingStudio.register_capability(
      :commentable_probe,
      source: "recording_studio_test_probe",
      child_recordables: "RecordingStudioComment"
    )

    assert_equal [], RecordingStudio.capability_parent_types_for("RecordingStudioComment")

    RecordingStudio.enable_capability(:commentable_probe, on: "RecordingStudioFolder")

    assert_equal ["RecordingStudioFolder"], RecordingStudio.capability_parent_types_for("RecordingStudioComment")
    assert_equal ["RecordingStudioComment"], RecordingStudio.child_recordable_types_for("RecordingStudioFolder")
    assert_equal [:commentable_probe],
                 RecordingStudio.parent_capabilities_for(
                   child_type: "RecordingStudioComment",
                   parent_type: "RecordingStudioFolder"
                 )
  end

  def test_configuration_to_h_excludes_removed_feature_flags
    refute_includes RecordingStudio.configuration.to_h.keys, :features
  end

  def test_allow_unauthorized_writes_defaults_to_false
    configuration = RecordingStudio::Configuration.new

    refute configuration.allow_unauthorized_writes
    assert_equal false, configuration.to_h.fetch(:allow_unauthorized_writes)
  end

  def test_instrumentation_enabled_alias_is_removed
    configuration = RecordingStudio::Configuration.new

    assert_raises(NoMethodError) { configuration.instrumentation_enabled }
    assert_raises(NoMethodError) { configuration.instrumentation_enabled = false }
    refute_respond_to configuration, :instrumentation_enabled
    refute_respond_to configuration, :instrumentation_enabled=
  end

  def test_merge_warns_on_removed_instrumentation_enabled_yaml_key
    configuration = RecordingStudio::Configuration.new
    configuration.event_notifications_enabled = true
    warnings = []
    original_warn = RecordingStudio::Warnings.method(:warn)

    RecordingStudio::Warnings.define_singleton_method(:warn) do |message|
      warnings << message
    end

    configuration.merge!("instrumentation_enabled" => false)

    assert_equal true, configuration.event_notifications_enabled
    assert_equal 1, warnings.size
    assert_includes warnings.first, "instrumentation_enabled"
    assert_includes warnings.first, "event_notifications_enabled"
  ensure
    RecordingStudio::Warnings.define_singleton_method(:warn, original_warn)
  end

  def test_configuration_to_h_reports_registered_hook_counts
    baseline = RecordingStudio.configuration.to_h.fetch(:hooks_registered).fetch(:after_initialize, 0)

    RecordingStudio.configuration.hooks.after_initialize {}

    current = RecordingStudio.configuration.to_h.fetch(:hooks_registered).fetch(:after_initialize, 0)
    assert_equal baseline + 1, current
  ensure
    RecordingStudio.configuration.hooks.clear!
  end
end
