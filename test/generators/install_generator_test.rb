# frozen_string_literal: true

require "test_helper"
require "rails/generators"
require "rails/generators/test_case"
require "generators/recording_studio/install/install_generator"

class InstallGeneratorTest < Rails::Generators::TestCase
  tests RecordingStudio::Generators::InstallGenerator
  destination File.expand_path("../tmp/install_generator", __dir__)

  def setup
    prepare_destination
    FileUtils.mkdir_p(File.join(destination_root, "config/initializers"))
    FileUtils.mkdir_p(File.join(destination_root, "db/migrate"))
    File.write(File.join(destination_root, "config/routes.rb"), "Rails.application.routes.draw do\nend\n")
  end

  def test_installs_routes_and_initializer
    generator_class = RecordingStudio::Generators::InstallGenerator
    original_prompt = generator_class.instance_method(:add_yaml_config?)

    generator_class.define_method(:add_yaml_config?) { false }
    run_generator

    assert_file "config/routes.rb", /mount RecordingStudio::Engine/
    assert_file "config/initializers/recording_studio.rb", /# config\.authorize_write/
    assert_file "config/initializers/recording_studio.rb", /allow_unauthorized_writes/
    assert_file "config/initializers/recording_studio.rb", /# config\.layout_page_transition = :none/
    assert_file "config/initializers/recording_studio.rb", /content_for :page_transition, "clear"/
    assert_file "config/initializers/recording_studio.rb", /# config\.layout_page_transition_loader = false/
  ensure
    generator_class.define_method(:add_yaml_config?, original_prompt)
  end

  def test_yaml_template_uses_event_notifications_enabled
    template = File.read(
      RecordingStudio::Engine.root.join(
        "lib/generators/recording_studio/install/templates/recording_studio.yml"
      )
    )

    assert_includes template, "event_notifications_enabled: true"
    refute_includes template, "instrumentation_enabled"
  end
end
