# frozen_string_literal: true

require "test_helper"

class DefaultLayoutTitleTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(name: "Layout Title")
    sign_in_as(@user)
    @original_app_name = RecordingStudio.configuration.app_name
  end

  teardown do
    RecordingStudio.configuration.app_name = @original_app_name
  end

  test "apostrophes and ampersands render once in the heading, title, and open graph tags" do
    title = "Write it like you'd tell a teammate"
    subtitle = "She'd ship it & move on"
    RecordingStudio.configuration.app_name = nil

    get default_layout_probe_punctuation_path, headers: modern_headers

    assert_response :success
    assert_select "h1", text: title, count: 1
    assert_select "p.fp-type-body", text: subtitle, count: 1
    assert_select "title", text: title
    assert_equal title, meta_content("og:title")
    assert_equal title, meta_content("og:site_name")
    assert_not_includes css_select("h1").first.text, "&#39;"
    assert_not_includes css_select("p.fp-type-body").first.text, "&#39;"
    assert_not_includes css_select("p.fp-type-body").first.text, "&amp;"
    assert_not_includes css_select("title").first.text, "&#39;"
    assert_not_includes meta_content("og:title"), "&#39;"
    assert_not_includes meta_content("og:title"), "&amp;"
    assert_not_includes meta_content("og:site_name"), "&#39;"
    refute_includes response.body, "&amp;#39;"
    refute_includes response.body, "&amp;amp;"
  end

  test "a plain script string in the title stays escaped" do
    script = "<script>alert(1)</script>"

    get default_layout_probe_script_title_path, headers: modern_headers

    assert_response :success
    assert_select "h1", text: script, count: 1
    assert_select "title", text: script
    assert_equal script, meta_content("og:title")
    assert_select "h1 script", count: 0
    assert_select "script", text: "alert(1)", count: 0
    refute_includes response.body, script
    assert_includes response.body, "&lt;script&gt;alert(1)&lt;/script&gt;"
    refute_includes response.body, "&amp;lt;script"
  end

  private

  def meta_content(property)
    css_select("meta[property='#{property}']").first["content"]
  end
end
