# frozen_string_literal: true

require_relative "../test_helper"

class DefaultLayoutPageTransitionLoaderDemoTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(name: "Layout Loader Demo")
    sign_in_as(@user)
    @original_transition = RecordingStudio.configuration.layout_page_transition
    @original_loader = RecordingStudio.configuration.layout_page_transition_loader
  end

  teardown do
    RecordingStudio.configuration.layout_page_transition = @original_transition
    RecordingStudio.configuration.layout_page_transition_loader = @original_loader
  end

  test "layout demo omits the loader until the host turns it on with a clear transition" do
    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_select ".fp-page-transition-loader", count: 0

    RecordingStudio.configuration.layout_page_transition = :clear
    RecordingStudio.configuration.layout_page_transition_loader = true
    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_select ".fp-page-transition-loader[hidden][role=status]", count: 1
    assert_select ".fp-page-transition-loader .fp-page-transition-loader-label", text: "Loading", count: 1
  end

  test "a page can replace the spinner and opt out of the transition" do
    RecordingStudio.configuration.layout_page_transition = :clear
    RecordingStudio.configuration.layout_page_transition_loader = true

    get layout_demo_contract_path(page_transition_loader: "helper"), headers: modern_headers

    assert_response :success
    assert_select ".fp-page-transition-loader [data-custom-page-transition-loader='helper']", text: "Still working", count: 1

    get layout_demo_contract_path(page_transition: "none", page_transition_loader: "helper"), headers: modern_headers

    assert_response :success
    assert_select ".fp-page-transition-loader", count: 0
    refute_includes response.body, "Still working"
  end
end
