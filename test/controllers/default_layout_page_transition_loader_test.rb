# frozen_string_literal: true

require "test_helper"

class DefaultLayoutPageTransitionLoaderTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(name: "Layout Loader")
    sign_in_as(@user)
    @original_transition = RecordingStudio.configuration.layout_page_transition
    @original_loader = RecordingStudio.configuration.layout_page_transition_loader
  end

  teardown do
    RecordingStudio.configuration.layout_page_transition = @original_transition
    RecordingStudio.configuration.layout_page_transition_loader = @original_loader
    remove_loader_partial
  end

  test "default layout source reads the loader slot, partial, and flag" do
    source = File.read(RecordingStudio::Engine.root.join("app/views/recording_studio/shared/_default_layout.html.erb"))

    assert_includes source, "content_for(:page_transition_loader)"
    assert_includes source, "recording_studio/default_layout_page_transition_loader"
    assert_includes source, "page_transition_loader: page_transition_loader"
    assert_includes source, "layout.page_transition_loader"
    assert_includes source, "page_transition == :clear"
  end

  test "default layout omits the page transition loader" do
    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_no_page_transition_loader
  end

  test "layout_page_transition_loader true shows the default spinner when the transition is clear" do
    RecordingStudio.configuration.layout_page_transition = :clear
    RecordingStudio.configuration.layout_page_transition_loader = true

    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_select "[data-controller='flat-pack--page-transition']", count: 1
    assert_default_page_transition_loader
  end

  test "layout_page_transition_loader true stays off when the transition is none" do
    RecordingStudio.configuration.layout_page_transition = :none
    RecordingStudio.configuration.layout_page_transition_loader = true

    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_not_includes @response.body, "flat-pack--page-transition"
    assert_no_page_transition_loader
  end

  test "content_for page_transition_loader replaces the default spinner" do
    RecordingStudio.configuration.layout_page_transition = :clear
    RecordingStudio.configuration.layout_page_transition_loader = true

    get layout_demo_contract_path(page_transition_loader: "slot"), headers: modern_headers

    assert_response :success
    assert_custom_page_transition_loader("slot", "Still working")
    refute_includes @response.body, "fp-page-transition-loader-label"
  end

  test "recording_studio_page_transition_loader replaces the default spinner" do
    RecordingStudio.configuration.layout_page_transition = :clear
    RecordingStudio.configuration.layout_page_transition_loader = true

    get layout_demo_contract_path(page_transition_loader: "helper"), headers: modern_headers

    assert_response :success
    assert_custom_page_transition_loader("helper", "Still working")
    refute_includes @response.body, "fp-page-transition-loader-label"
  end

  test "content_for page_transition none skips the loader when config and markup are set" do
    RecordingStudio.configuration.layout_page_transition = :clear
    RecordingStudio.configuration.layout_page_transition_loader = true

    get layout_demo_contract_path(page_transition: "none", page_transition_loader: "slot"), headers: modern_headers

    assert_response :success
    assert_not_includes @response.body, "flat-pack--page-transition"
    assert_no_page_transition_loader
    refute_includes @response.body, "Still working"
  end

  test "partial fallback fills the loader when the slot is blank" do
    write_loader_partial
    RecordingStudio.configuration.layout_page_transition = :clear

    get default_layout_probe_loader_path, headers: modern_headers

    assert_response :success
    assert_custom_page_transition_loader("partial", "Partial loader")
    refute_includes @response.body, "Slot loader"
  end

  test "page slot wins over the loader partial" do
    write_loader_partial
    RecordingStudio.configuration.layout_page_transition = :clear

    get default_layout_probe_loader_path(page_transition_loader: "slot"), headers: modern_headers

    assert_response :success
    assert_custom_page_transition_loader("slot", "Slot loader")
    refute_includes @response.body, "Partial loader"
  end

  test "helper slot wins over the loader partial" do
    write_loader_partial
    RecordingStudio.configuration.layout_page_transition = :clear

    get default_layout_probe_loader_path(page_transition_loader: "helper"), headers: modern_headers

    assert_response :success
    assert_custom_page_transition_loader("helper", "Helper loader")
    refute_includes @response.body, "Partial loader"
  end

  test "page transition none skips the partial loader" do
    write_loader_partial
    RecordingStudio.configuration.layout_page_transition = :clear
    RecordingStudio.configuration.layout_page_transition_loader = true

    get default_layout_probe_loader_path(page_transition: "none"), headers: modern_headers

    assert_response :success
    assert_not_includes @response.body, "flat-pack--page-transition"
    assert_no_page_transition_loader
    refute_includes @response.body, "Partial loader"
  end

  private

  def probe_partial_root
    Rails.root.join("tmp/default_layout_probe/recording_studio")
  end

  def write_loader_partial
    FileUtils.mkdir_p(probe_partial_root)
    File.write(
      probe_partial_root.join("_default_layout_page_transition_loader.html.erb"),
      %(<p data-custom-page-transition-loader="partial">Partial loader</p>\n)
    )
    clear_probe_cache
  end

  def remove_loader_partial
    FileUtils.rm_f(probe_partial_root.join("_default_layout_page_transition_loader.html.erb"))
    clear_probe_cache if defined?(DefaultLayoutProbeController)
  end

  def clear_probe_cache
    DefaultLayoutProbeController.view_paths.each do |resolver|
      resolver.clear_cache if resolver.respond_to?(:clear_cache)
    end
  end

  def assert_no_page_transition_loader
    assert_select ".fp-page-transition-loader", count: 0
  end

  def assert_default_page_transition_loader
    assert_select ".fp-page-transition-loader[hidden][role=status]", count: 1
    assert_select ".fp-page-transition-loader .fp-page-transition-loader-label", text: "Loading", count: 1
    assert_select ".fp-page-transition-loader [data-custom-page-transition-loader]", count: 0
  end

  def assert_custom_page_transition_loader(source, text)
    assert_select ".fp-page-transition-loader[hidden][role=status]", count: 1
    assert_select ".fp-page-transition-loader [data-custom-page-transition-loader='#{source}']", text: text, count: 1
    assert_select ".fp-page-transition-loader .sr-only", text: "Loading", count: 1
  end
end
