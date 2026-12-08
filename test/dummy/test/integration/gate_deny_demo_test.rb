# frozen_string_literal: true

require_relative "../test_helper"

class GateDenyDemoTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(name: "Gate Deny Host")
    sign_in_as(@user)
  end

  test "the host route opens the closed door" do
    get gate_deny_path, headers: modern_headers

    assert_response :success
    assert_select "a[href='#{gate_deny_editor_path}']", text: "Open the page"
    assert_select "turbo-frame#gate-deny-auto-screen"
  end

  test "the host frame renders the shipped panel" do
    get gate_deny_editor_path, headers: modern_headers("Turbo-Frame" => "gate-deny-auto-screen")

    assert_response :success
    assert_select "turbo-frame#gate-deny-auto-screen h3", text: "You can't open this yet"
    assert_select "a[data-turbo-frame='_top'][href='#{gate_deny_plans_path}']", text: "See options"
  end

  test "the host full page redirects" do
    get gate_deny_editor_path, headers: modern_headers

    assert_redirected_to gate_deny_plans_path
  end
end
