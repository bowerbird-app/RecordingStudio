# frozen_string_literal: true

require_relative "../test_helper"

class DefaultLayoutHooksDemoTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(name: "Layout Hooks Demo")
    sign_in_as(@user)
  end

  test "hooks page shows the backdrop, the notes link, and both end lines" do
    get layout_demo_hooks_path, headers: modern_headers

    assert_response :success
    assert_select "title", text: "Shared shell"
    assert_select "body[data-recording-studio-default-layout='true']", count: 1
    assert_select ".fp-backdrop-media img[alt=''][decoding='async'][fetchpriority='low'][src='/layout-backdrop.svg']", count: 1
    assert_select "header .fp-top-nav__right a[href='#{recordings_path}']", text: "Notes", count: 1
    assert_match(/\A<!DOCTYPE html>/, response.body)

    body = response.body
    page = body.index("The page itself is just this note.")
    partial_end = body.index("This sits after the page.")
    page_end = body.index("This one comes from the page.")
    close = body.index("</body>")

    assert_operator page, :<, partial_end
    assert_operator partial_end, :<, page_end
    assert_operator page_end, :<, close
    refute_includes body.split("<body", 2).first, "This sits after the page."
  end

  test "other default layout pages stay free of the hooks demo" do
    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_select "[data-flat-pack-layout-background]", count: 0
    assert_select "a", text: "Notes", count: 0
    refute_includes response.body, "This sits after the page."
    refute_includes response.body, "This one comes from the page."
    assert_match(/\A<!DOCTYPE html>/, response.body)
  end
end
