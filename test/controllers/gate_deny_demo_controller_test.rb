# frozen_string_literal: true

require "test_helper"

class GateDenyDemoControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(name: "Gate Deny User")
    sign_in_as(@user)
    @display = RecordingStudio.configuration.gate_deny_display
  end

  teardown do
    RecordingStudio.configuration.gate_deny_display = @display if @display
  end

  test "show offers the page, the window, and a save" do
    get gate_deny_path, headers: modern_headers

    assert_response :success
    assert_select "title", text: "Closed door"
    assert_select "a[href='#{gate_deny_editor_path}']", text: "Open the page"
    assert_select "[data-modal-id='gate-deny-fields']", text: "Open the upgrade"
    assert_select "[data-modal-id='gate-deny-auto']", text: "Open in a window"
    assert_select "[data-modal-id='gate-deny-note']", text: "Open our note"
    assert_select "[data-modal-id='gate-deny-page']", text: "Open and move on"
    assert_select "turbo-frame#gate-deny-fields-screen[src='#{gate_deny_editor_path(copy: 'fields')}']"
    assert_select "turbo-frame#gate-deny-auto-screen[src='#{gate_deny_editor_path}']"
    assert_select "turbo-frame#gate-deny-note-screen[src='#{gate_deny_editor_path(copy: 'custom')}']"
    assert_select "turbo-frame#gate-deny-page-screen[src='#{gate_deny_editor_path(display: 'page')}']"
    assert_select "turbo-frame#gate-deny-save form[action='#{gate_deny_editor_path}']"
    assert_select "turbo-frame#gate-deny-leave form[action='#{gate_deny_editor_path(display: 'page')}']"
  end

  test "full page get redirects to the next page" do
    get gate_deny_editor_path, headers: modern_headers

    assert_redirected_to gate_deny_plans_path
    follow_redirect!
    assert_response :success
    assert_select "title", text: "Plans"
  end

  test "full page post redirects" do
    post gate_deny_editor_path, headers: modern_headers

    assert_redirected_to gate_deny_plans_path
  end

  test "full page display page still redirects" do
    get gate_deny_editor_path(display: "page"), headers: modern_headers

    assert_redirected_to gate_deny_plans_path
  end

  test "a turbo frame named _top is a full page redirect" do
    get gate_deny_editor_path, headers: frame_headers("_top")

    assert_redirected_to gate_deny_plans_path
  end

  test "full page with no location is forbidden" do
    get gate_deny_editor_path(place: "blank"), headers: modern_headers

    assert_response :forbidden
    assert_empty response.body
  end

  test "full page refuses another host" do
    error = assert_raises(ActionController::Redirecting::UnsafeRedirectError) do
      get gate_deny_editor_path(place: "outside"), headers: modern_headers
    end

    assert_match(/evil\.example/, error.message)
  end

  test "frame get renders the panel in that frame" do
    get gate_deny_editor_path, headers: frame_headers("gate-deny-auto-screen")

    assert_denied_panel("gate-deny-auto-screen", gate_deny_plans_path)
  end

  test "frame writes render the panel in that frame" do
    %i[post patch put delete].each do |verb|
      public_send(verb, gate_deny_editor_path, headers: frame_headers("editor-frame"))

      assert_denied_panel("editor-frame", gate_deny_plans_path)
    end
  end

  test "a host partial replaces the shipped panel" do
    with_denied_override("Ask the owner.") do
      get gate_deny_editor_path, headers: frame_headers("editor-frame")
    end

    assert_response :success
    assert_select "turbo-frame#editor-frame", text: "Ask the owner."
    assert_select "turbo-frame#editor-frame", text: /You can't open this yet/, count: 0
  end

  test "frame fields from the decision replace the fallback copy" do
    get gate_deny_editor_path(copy: "fields"), headers: frame_headers("editor-frame")

    assert_denied_panel(
      "editor-frame",
      gate_deny_plans_path,
      title: "Upgrade to use embargoes",
      subtitle: "Embargoes are on the Pro plan.",
      button: "See plans"
    )
  end

  test "blank and unknown panel fields fall back" do
    %w[blank unknown].each do |copy|
      get gate_deny_editor_path(copy: copy), headers: frame_headers("editor-frame")

      assert_denied_panel("editor-frame", gate_deny_plans_path)
    end
  end

  test "panel fields are plain text" do
    get gate_deny_editor_path(copy: "markup"), headers: frame_headers("editor-frame")

    assert_denied_panel(
      "editor-frame",
      gate_deny_plans_path,
      title: "<script>alert(1)</script>",
      subtitle: "Still plain text.",
      button: "See plans"
    )
    refute_includes response.body, "<script>alert"
  end

  test "a per-gate partial renders with the same locals" do
    get gate_deny_editor_path(copy: "custom"), headers: frame_headers("editor-frame")

    assert_custom_panel(
      "Embargoes are a paid extra",
      "Turn them on from your plan.",
      "Look at plans"
    )
  end

  test "a per-gate partial uses fallback copy when fields are missing" do
    get gate_deny_editor_path(copy: "partial_only"), headers: frame_headers("editor-frame")

    assert_custom_panel(
      "You can't open this yet",
      "Your account doesn't include this.",
      "See options"
    )
  end

  test "a partial path that is not a plain name renders the shipped panel" do
    %w[partial_dot partial_slash partial_blank partial_number].each do |copy|
      get gate_deny_editor_path(copy: copy), headers: frame_headers("editor-frame")

      assert_denied_panel("editor-frame", gate_deny_plans_path)
      assert_select "h2", text: "Embargoes are a paid extra", count: 0
    end
  end

  test "site display page renders the turbo reload document" do
    with_display(:page) do
      get gate_deny_editor_path, headers: frame_headers("editor-frame")
    end

    assert_breakout
  end

  test "site display page still redirects a full page" do
    with_display(:page) do
      get gate_deny_editor_path, headers: modern_headers
    end

    assert_redirected_to gate_deny_plans_path
  end

  test "details display page wins over the site default" do
    get gate_deny_editor_path(display: "page"), headers: frame_headers("editor-frame")

    assert_breakout
  end

  test "details display auto wins over site display page" do
    with_display(:page) do
      get gate_deny_editor_path(display: "auto"), headers: frame_headers("editor-frame")
    end

    assert_denied_panel("editor-frame", gate_deny_plans_path)
  end

  test "a string display in details is an override" do
    get gate_deny_editor_path(display: "page", display_as: "text"), headers: frame_headers("editor-frame")

    assert_breakout
  end

  test "an unknown details display leaves the site default" do
    get gate_deny_editor_path(display: "banner", display_as: "text"), headers: frame_headers("editor-frame")

    assert_denied_panel("editor-frame", gate_deny_plans_path)

    with_display(:page) do
      get gate_deny_editor_path(display: "banner", display_as: "text"), headers: frame_headers("editor-frame")
    end

    assert_breakout
  end

  test "a frame links a same host url and skips other origins" do
    get gate_deny_editor_path(place: "same"), headers: frame_headers("editor-frame")
    assert_denied_panel("editor-frame", "#{request_base}#{gate_deny_plans_path}")

    get gate_deny_editor_path(place: "outside"), headers: frame_headers("editor-frame")
    assert_panel_without_link

    get gate_deny_editor_path(place: "scheme"), headers: frame_headers("editor-frame")
    assert_panel_without_link

    get gate_deny_editor_path(place: "script"), headers: frame_headers("editor-frame")
    assert_panel_without_link

    get gate_deny_editor_path(place: "blank"), headers: frame_headers("editor-frame")
    assert_panel_without_link
  end

  test "page display does not break out to another host" do
    get gate_deny_editor_path(place: "outside", display: "page"), headers: frame_headers("editor-frame")

    assert_panel_without_link
  end

  private

  def frame_headers(frame_id)
    modern_headers("Turbo-Frame" => frame_id)
  end

  def with_display(display)
    RecordingStudio.configuration.gate_deny_display = display
    yield
  end

  def with_denied_override(body)
    root = Rails.root.join("tmp/gate_deny_host_override")
    FileUtils.mkdir_p(root.join("recording_studio/gates"))
    File.write(root.join("recording_studio/gates/_denied.html.erb"), body)
    original = GateDenyDemoController.view_paths
    GateDenyDemoController.prepend_view_path(root)
    yield
  ensure
    GateDenyDemoController.view_paths = original if original
    FileUtils.rm_rf(root) if root
  end

  def assert_denied_panel(
    frame_id,
    location,
    title: "You can't open this yet",
    subtitle: "Your account doesn't include this.",
    button: "See options"
  )
    assert_response :success
    assert_equal "text/html", response.media_type
    assert_select "turbo-frame##{frame_id}", count: 1
    assert_select "turbo-frame##{frame_id} h3", text: title
    assert_select "turbo-frame##{frame_id} p", text: subtitle
    assert_select "turbo-frame##{frame_id} a[href='#{location}'][data-turbo-frame='_top']", text: button
    assert_select "meta[name=turbo-visit-control]", count: 0
  end

  def assert_panel_without_link
    assert_response :success
    assert_select "h3", text: "You can't open this yet"
    assert_select "a", count: 0
    assert_select "meta[name=turbo-visit-control]", count: 0
  end

  def assert_breakout
    assert_response :success
    assert_equal "text/html", response.media_type
    assert_select "meta[name=turbo-visit-control][content=reload]", count: 1
    assert_select "turbo-frame", count: 0
    assert_select "title", text: "You can't open this yet"
  end

  def assert_custom_panel(title, subtitle, button)
    assert_response :success
    assert_select "turbo-frame#editor-frame h2", text: title
    assert_select "turbo-frame#editor-frame p", text: subtitle
    assert_select "turbo-frame#editor-frame a[href='#{gate_deny_plans_path}'][data-turbo-frame='_top']", text: button
    assert_select "turbo-frame#editor-frame h3", count: 0
  end

  def request_base
    "http://www.example.com"
  end
end
