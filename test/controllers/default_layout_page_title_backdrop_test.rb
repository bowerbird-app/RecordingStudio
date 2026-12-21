# frozen_string_literal: true

require "test_helper"

class DefaultLayoutPageTitleBackdropTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(name: "Layout Title Backdrop")
    sign_in_as(@user)
  end

  test "default layout source puts fp-on-backdrop on PageTitle and not on TopNav" do
    source = File.read(RecordingStudio::Engine.root.join("app/views/recording_studio/shared/_default_layout.html.erb"))

    assert_includes(
      source,
      'FlatPack::PageTitle::Component.new(title: heading, subtitle: subtitle, class: "fp-on-backdrop")'
    )
    top_nav = source.lines.find { |line| line.include?("FlatPack::TopNav::Component.new") }
    assert top_nav, "missing TopNav render"
    refute_includes top_nav, "fp-on-backdrop"
  end

  test "a page without a backdrop still renders the title with fp-on-backdrop" do
    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_select "[data-flat-pack-layout-background]", count: 0
    assert_select ".fp-backdrop", count: 0
    assert_page_title_on_backdrop "Default Layout Demo"
    assert_top_nav_without_on_backdrop
    assert_select "header .fp-button-group-menu__row a[data-fp-style=ghost]", minimum: 1
  end

  test "a page with a backdrop renders the title with fp-on-backdrop" do
    get layout_demo_background_image_path, headers: modern_headers

    assert_response :success
    assert_select "[data-flat-pack-layout-background='true'] .fp-backdrop[aria-hidden='true']", count: 1
    assert_page_title_on_backdrop "Background image"
    assert_select "header.fp-top-nav", count: 0
  end

  test "a backdrop page with top nav keeps fp-on-backdrop off the bar" do
    get layout_demo_hooks_path, headers: modern_headers

    assert_response :success
    assert_select "[data-flat-pack-layout-background='true'] .fp-backdrop[aria-hidden='true']", count: 1
    assert_page_title_on_backdrop "Shared shell"
    assert_top_nav_without_on_backdrop
    assert_select "header .fp-top-nav__right a", text: "Notes", count: 1
  end

  private

  def assert_page_title_on_backdrop(title)
    assert_select "main div.fp-on-backdrop h1", text: title, count: 1
    assert_select "main div.fp-on-backdrop p.fp-type-body", minimum: 1
  end

  def assert_top_nav_without_on_backdrop
    assert_select "header.fp-top-nav", count: 1
    assert_select "header.fp-top-nav.fp-on-backdrop", count: 0
    assert_select "header.fp-top-nav .fp-on-backdrop", count: 0
  end
end
