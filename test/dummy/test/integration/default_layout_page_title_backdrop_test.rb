# frozen_string_literal: true

require_relative "../test_helper"

class DefaultLayoutPageTitleBackdropDemoTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(name: "Layout Title Backdrop Demo")
    sign_in_as(@user)
  end

  test "layout demo without a backdrop renders the page title on backdrop class" do
    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_select "body[data-recording-studio-default-layout='true']", count: 1
    assert_select "[data-flat-pack-layout-background]", count: 0
    assert_select "main div.fp-on-backdrop h1", text: "Default Layout Demo", count: 1
    assert_select "header.fp-top-nav", count: 1
    assert_select "header.fp-top-nav.fp-on-backdrop", count: 0
    assert_select "header .fp-button-group-menu__row a[data-fp-style=ghost]", minimum: 1
  end

  test "background image demo renders the page title on backdrop class over the wash" do
    get layout_demo_background_image_path, headers: modern_headers

    assert_response :success
    assert_select "body[data-recording-studio-default-layout='true']", count: 1
    assert_select "[data-flat-pack-layout-background='true'] .fp-backdrop[aria-hidden='true']", count: 1
    assert_select "main div.fp-on-backdrop h1", text: "Background image", count: 1
    assert_select "main div.fp-on-backdrop p.fp-type-body", text: "A photo sits behind this page.", count: 1
  end

  test "hooks demo keeps the top nav off fp-on-backdrop over a backdrop" do
    get layout_demo_hooks_path, headers: modern_headers

    assert_response :success
    assert_select "[data-flat-pack-layout-background='true'] .fp-backdrop[aria-hidden='true']", count: 1
    assert_select "main div.fp-on-backdrop h1", text: "Shared shell", count: 1
    assert_select "header.fp-top-nav", count: 1
    assert_select "header.fp-top-nav.fp-on-backdrop", count: 0
    assert_select "header .fp-top-nav__right a", text: "Notes", count: 1
  end
end
