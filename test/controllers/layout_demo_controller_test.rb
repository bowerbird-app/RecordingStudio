# frozen_string_literal: true

require "test_helper"

class LayoutDemoControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(name: "Layout Demo User")
    sign_in_as(@user)
  end

  test "show renders default layout with page nav" do
    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_select "title", text: "Default Layout Demo"
    assert_select "html[lang=en][dir=ltr][data-theme=rounded] body[data-recording-studio-default-layout=true]", count: 1
    assert_select "body[data-theme]", count: 0
    assert_select "meta[name='recording-studio-demo'][content='default-layout']", count: 1
    assert_select "[data-fp-page-layout-width=default][data-fp-page-layout-top-nav-width=content]", count: 1
    assert_default_top_nav
    assert_select "header nav[aria-label='Page navigation']", count: 1
    assert_select "nav[data-flat-pack--page-nav-fallback-url-value='#{workspaces_path}']", count: 1
    assert_round_default "nav button[aria-label='Go back']"
    assert_select "nav a[aria-label='Go back']", count: 0
    assert_round_default "a[href='#{workspaces_path}'][aria-label='Close demo']"
    assert_select "[data-flat-pack--top-nav-target='toggle']", count: 0
    assert_select "header .fp-top-nav__right .fp-button-group-menu[data-variant=outlined]", count: 1
    assert_select "header .fp-top-nav__right a[aria-label='New note']", count: 0
    assert_select "header .fp-button-group-menu__row.fp-button-group--outlined a[data-fp-style=ghost]", minimum: 1
    assert_select "header a[data-fp-style=primary]", count: 0
    assert_select "header .fp-button-group-menu__trigger", count: 1
    assert_registered_page_action(new_workspace_path, "Create workspace")
    assert_select "main .fp-button-group-menu", count: 0
    assert_includes @response.body, "Go back"
    assert_includes @response.body, "Close demo"
    assert_includes @response.body, "Create workspace"
    assert_not_includes @response.body, "flat-pack--sidebar-group"
  end

  test "default layout writes a non-english locale as a bcp 47 lang" do
    with_html_locale(:pt_BR) do
      get layout_demo_path, headers: modern_headers
    end

    assert_response :success
    assert_select "html[lang=pt-BR][dir=ltr][data-theme=rounded]", count: 1
  end

  test "default layout sets dir from recording_studio.direction" do
    with_html_locale(:ar) do
      I18n.backend.store_translations(:ar, recording_studio: { direction: "rtl" })
      get layout_demo_path, headers: modern_headers
    end

    assert_response :success
    assert_select "html[lang=ar][dir=rtl][data-theme=rounded]", count: 1
  end

  test "default layout page nav buttons use medium size for every role" do
    styles = page_nav_button_group_styles(default_layout_source)

    assert_includes styles, "primary: {style: :ghost, size: :md}"
    assert_includes styles, "secondary: {style: :ghost, size: :md}"
    assert_includes styles, "destructive: {style: :ghost, size: :md}"
    refute_includes styles, "size: :sm"
    assert_equal 3, styles.scan("size: :md").length

    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_medium_page_action(recordings_path, "Publish")
    assert_medium_page_action(new_workspace_path, "Create workspace")
    assert_medium_page_action(events_path, "Delete")
    assert_select "nav button[aria-label='Go back'][class*='button-round-size-md']", count: 1
  end

  test "show keeps the back row as the only left child" do
    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_select "header .fp-top-nav__left a[aria-label='Studio']", count: 0
    assert_select "header .fp-top-nav__left a[aria-label='Open notes']", count: 0
    assert_select "header .fp-top-nav__left > nav[aria-label='Page navigation']", count: 1
    assert_select "header .fp-top-nav__left > *", count: 1
  end

  test "show publishes open graph tags from the layout" do
    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_select "meta[property='og:title'][content='Default Layout Demo']", count: 1
    assert_select "meta[property='og:type'][content='website']", count: 1
    assert_select "meta[name='description'][content*='SEO']", count: 1
    assert_select "meta[property='og:image']", count: 0
    assert_select "meta[property='og:site_name'][content='Custom App Name']", count: 1
    assert_select "meta[property='og:description'][content*='SEO']", count: 1
  end

  test "show falls back to configured app_name when no title content_for is set" do
    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_select "title", text: "Default Layout Demo"
    assert_select "meta[property='og:site_name'][content='Custom App Name']", count: 1
  end

  test "default layout template keeps the host contract slots, assets, and alerts" do
    source = default_layout_source
    %w[head seo_description].each { |slot| assert_includes source, slot }
    assert_layout_content_reads(source)
    removed = %w[
      body_theme seo_image page_nav_back_url page_nav_anchor_url
      recording_studio_page_nav mobile_actions: config.page_nav_styles render_page_nav
      FlatPack::PageNavStyles defined?(FlatPack recording-studio-back-button history.back
    ]
    removed.each { |snippet| refute_includes source, snippet }
    kept = [
      "flat_pack_page_nav_tag", "page_nav_button_group", "content_for(:page_nav_left)",
      "content_for(:page_nav_left_after)", "content_for(:page_nav_right)",
      "safe_join([page_nav_left, back_row, page_nav_left_after].compact)",
      "safe_join([page_nav_right, page_buttons].compact)",
      "collapse: :menu", "padding: :none", "size: :lg", "variant: :outlined", "style: :ghost",
      "FlatPack::PageLayout::Component", "width: page_width", "page_transition: page_transition",
      "layout.background",
      'alt: ""', 'decoding: "async"', 'fetchpriority: "low"',
      "FlatPack::TopNav::Component", "FlatPack::PageTitle::Component", 'class: "fp-on-backdrop"', "FlatPack::Flash::Component",
      "flat_pack/variables", "flat_pack/application", "flat_pack/rich_text",
      "<html <%= recording_studio_html_attributes %>>"
    ]
    kept.each { |snippet| assert_includes source, snippet }
    %w[PageNavRoleStyles::SOLID floating_top_nav mobile_menu].each { |snippet| refute_includes source, snippet }
    refute_includes source, "data-recording-studio-default-layout=\"true\" data-theme"
  end

  test "default layout loads flatpack before the host tailwind sheet" do
    source = default_layout_source

    assert_includes source, "viewport-fit=cover"
    assert_includes source, "gap: :lg"
    refute_includes source, 'class: "mb-4"'
    assert source.index("flat_pack/variables") < source.index("flat_pack/application")
    assert source.index("flat_pack/application") < source.index("flat_pack/rich_text")
    assert source.index("flat_pack/rich_text") < source.index('stylesheet_link_tag "tailwind"')
  end

  test "host shell stays on the sidebar layout" do
    host_shell = File.read(Rails.root.join("app/views/layouts/application.html.erb"))

    assert_includes host_shell, "FlatPack::SidebarLayout::Component"
    assert_includes host_shell, "FlatPack::Alert::Component"
    assert_includes host_shell, "FlatPack::SkipLink::Component"
    assert_includes host_shell, "FlatPack::Grid::Component"
    assert_includes host_shell, "gap: :lg"
    assert_includes host_shell, "fp-layout-content"
    assert_includes host_shell, 'id="main"'
    assert_includes host_shell, "viewport-fit=cover"
    assert_includes host_shell, "flat_pack/variables"
    assert_includes host_shell, "flat_pack/application"
    assert_includes host_shell, "page_nav_button_group"
    assert_includes host_shell, "<html <%= recording_studio_html_attributes %>>"
    assert host_shell.index("flat_pack/variables") < host_shell.index("flat_pack/application")
    assert host_shell.index("flat_pack/rich_text") < host_shell.index('stylesheet_link_tag "tailwind"')
    refute_match(/<body[^>]*data-theme/, host_shell)
  end

  test "custom page nav right renders without a registered button group" do
    get layout_demo_page_nav_right_path, headers: modern_headers

    assert_response :success
    assert_default_top_nav
    assert_select "header .fp-top-nav__right a[aria-label='New note'][href='#{new_workspace_path}']", count: 1
    assert_select "header .fp-button-group-menu", count: 0
    assert_select "nav button[aria-label='Go back']", count: 0
  end

  test "content_for page nav right renders without a registered button group" do
    get layout_demo_page_nav_content_for_path, headers: modern_headers

    assert_response :success
    assert_default_top_nav
    assert_select "header .fp-top-nav__right a[aria-label='New note'][href='#{new_workspace_path}']", count: 1
    assert_select "header .fp-button-group-menu", count: 0
  end

  test "custom page nav left renders without a back row" do
    get layout_demo_page_nav_left_path, headers: modern_headers

    assert_response :success
    assert_default_top_nav
    assert_select "header .fp-top-nav__left > img[src='/icon.png'][alt='']", count: 1
    assert_select "header .fp-top-nav__left > a[aria-label='Studio'][href='#{root_path}']", text: "Studio", count: 1
    assert_select "header .fp-top-nav__left > *", count: 2
    assert_select "header .fp-top-nav__left nav[aria-label='Page navigation']", count: 0
    assert_select "nav button[aria-label='Go back']", count: 0
    assert_select "header .fp-button-group-menu", count: 0
  end

  test "content_for page nav left renders without a back row" do
    get layout_demo_page_nav_left_content_for_path, headers: modern_headers

    assert_response :success
    assert_default_top_nav
    assert_select "header .fp-top-nav__left > a[aria-label='Studio'][href='#{root_path}']", text: "Studio", count: 1
    assert_select "nav button[aria-label='Go back']", count: 0
    assert_select "header .fp-button-group-menu", count: 0
  end

  test "page nav left sits before the back row in the left slot" do
    get layout_demo_page_nav_left_with_back_path, headers: modern_headers

    assert_response :success
    assert_default_top_nav
    assert_select "header .fp-top-nav__left > img[src='/icon.png']", count: 1
    assert_select "header .fp-top-nav__left > a[aria-label='Studio'][href='#{root_path}']", text: "Studio", count: 1
    assert_select "header .fp-top-nav__left > nav[aria-label='Page navigation']", count: 1
    assert_select "header .fp-top-nav__left > *", count: 3
    assert_round_default "nav button[aria-label='Go back']"
    assert_round_default "a[href='#{workspaces_path}'][aria-label='Close demo']"
    assert_select "header .fp-button-group-menu", count: 0

    left = css_select("header .fp-top-nav__left").first.to_html
    assert_operator left.index("/icon.png"), :<, left.index("Studio")
    assert_operator left.index("Studio"), :<, left.index("Page navigation")
  end

  test "page nav left after alone draws the top nav" do
    get layout_demo_page_nav_left_after_path, headers: modern_headers

    assert_response :success
    assert_default_top_nav
    assert_select(
      "header .fp-top-nav__left > a[aria-label='Open notes'][href='#{recordings_path}']",
      text: "Open notes",
      count: 1
    )
    assert_select "header .fp-top-nav__left > *", count: 1
    assert_select "header .fp-top-nav__left nav[aria-label='Page navigation']", count: 0
    assert_select "nav button[aria-label='Go back']", count: 0
    assert_select "header .fp-button-group-menu", count: 0
  end

  test "page nav left, the back row, then page nav left after" do
    get layout_demo_page_nav_left_after_with_back_path, headers: modern_headers

    assert_response :success
    assert_default_top_nav
    assert_select "header .fp-top-nav__left > img[src='/icon.png']", count: 1
    assert_select "header .fp-top-nav__left > a[aria-label='Studio'][href='#{root_path}']", text: "Studio", count: 1
    assert_select "header .fp-top-nav__left > nav[aria-label='Page navigation']", count: 1
    assert_select(
      "header .fp-top-nav__left > a[aria-label='Open notes'][href='#{recordings_path}']",
      text: "Open notes",
      count: 1
    )
    assert_select "header .fp-top-nav__left > *", count: 4
    assert_round_default "nav button[aria-label='Go back']"
    assert_round_default "a[href='#{workspaces_path}'][aria-label='Close demo']"

    left = css_select("header .fp-top-nav__left").first.to_html
    assert_operator left.index("Studio"), :<, left.index("Page navigation")
    assert_operator left.index("Page navigation"), :<, left.index("Open notes")
  end

  test "registered page actions and page nav right sit together in the right slot" do
    get layout_demo_page_nav_both_path, headers: modern_headers

    assert_response :success
    assert_default_top_nav
    assert_select "header .fp-top-nav__right .fp-button-group-menu[data-variant=outlined]", count: 1
    assert_registered_page_action(new_workspace_path, "Create workspace")
    assert_select "header .fp-top-nav__right a[aria-label='New note'][href='#{new_workspace_path}']", count: 1

    right = css_select("header .fp-top-nav__right").first.to_html
    assert_operator right.index("New note"), :<, right.index("fp-button-group-menu")
  end

  test "show omits the page background when no image is set" do
    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_select "[data-fp-page-layout-width=default]", count: 1
    assert_select "[data-flat-pack-layout-background]", count: 0
    assert_select ".fp-backdrop", count: 0
    assert_select ".fp-backdrop-media img", count: 0
  end

  test "background image helper renders the page layout backdrop" do
    get layout_demo_background_image_path, headers: modern_headers

    assert_response :success
    assert_select "[data-fp-page-layout-width=wide]", count: 1
    assert_background_image "/layout-backdrop.svg"
  end

  test "content_for background image renders the page layout backdrop" do
    get layout_demo_background_content_for_path, headers: modern_headers

    assert_response :success
    assert_select "[data-fp-page-layout-width=narrow]", count: 1
    assert_background_image "/icon.png"
  end

  test "page width helper renders narrow and full" do
    get layout_demo_page_width_narrow_path, headers: modern_headers

    assert_response :success
    assert_select "[data-fp-page-layout-width=narrow]", count: 1

    get layout_demo_page_width_full_path, headers: modern_headers

    assert_response :success
    assert_select "[data-fp-page-layout-width=full]", count: 1
  end

  test "default layout renders flatpack assets, toasts, and content_for slots" do
    get layout_demo_contract_path, headers: modern_headers

    assert_response :success
    assert_select "body[data-recording-studio-default-layout='true']", count: 1
    assert_select "link[rel=stylesheet][href*='flat_pack/variables']", minimum: 1
    assert_select "link[rel=stylesheet][href*='flat_pack/application']", minimum: 1
    assert_select "link[rel=stylesheet][href*='flat_pack/rich_text']", minimum: 1
    assert_toast_flash
    assert_select ".mb-4", text: /Saved the page/, count: 0
    assert_select ".mb-4", text: /Could not save the page/, count: 0
    assert_select "title", text: "Default Layout Demo"
    assert_select "meta[name='recording-studio-demo'][content='default-layout']", count: 1
    assert_not_includes @response.body, "flat-pack--sidebar-layout"
  end

  test "content_for flash_style inline renders alerts and no toast region" do
    get layout_demo_contract_path(flash_style: "inline"), headers: modern_headers

    assert_response :success
    assert_inline_flash
    assert_select ".grid[class*='gap-[var(--stack-gap-lg)]']", minimum: 1
  end

  test "layout_flash_style inline renders alerts when the page sets no slot" do
    original = RecordingStudio.configuration.layout_flash_style
    RecordingStudio.configuration.layout_flash_style = :inline

    get layout_demo_contract_path, headers: modern_headers

    assert_response :success
    assert_inline_flash
  ensure
    RecordingStudio.configuration.layout_flash_style = original
  end

  test "content_for flash_style wins over layout_flash_style" do
    original = RecordingStudio.configuration.layout_flash_style
    RecordingStudio.configuration.layout_flash_style = :inline

    get layout_demo_contract_path(flash_style: "toast"), headers: modern_headers

    assert_response :success
    assert_toast_flash
  ensure
    RecordingStudio.configuration.layout_flash_style = original
  end

  test "an unknown flash_style falls back to the configured default" do
    get layout_demo_contract_path(flash_style: "banner"), headers: modern_headers

    assert_response :success
    assert_toast_flash
  end

  test "default page transition omits the flatpack controller" do
    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_not_includes @response.body, "flat-pack--page-transition"
  end

  test "layout_page_transition clear connects the flatpack controller" do
    original = RecordingStudio.configuration.layout_page_transition
    RecordingStudio.configuration.layout_page_transition = :clear

    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_select "[data-controller='flat-pack--page-transition']", count: 1
  ensure
    RecordingStudio.configuration.layout_page_transition = original
  end

  test "content_for page_transition clear wins over the configured default" do
    get layout_demo_contract_path(page_transition: "clear"), headers: modern_headers

    assert_response :success
    assert_select "[data-controller='flat-pack--page-transition']", count: 1
  end

  test "content_for page_transition none wins over layout_page_transition clear" do
    original = RecordingStudio.configuration.layout_page_transition
    RecordingStudio.configuration.layout_page_transition = :clear

    get layout_demo_contract_path(page_transition: "none"), headers: modern_headers

    assert_response :success
    assert_not_includes @response.body, "flat-pack--page-transition"
  ensure
    RecordingStudio.configuration.layout_page_transition = original
  end

  test "an unknown page_transition falls back to the configured default" do
    original = RecordingStudio.configuration.layout_page_transition
    RecordingStudio.configuration.layout_page_transition = :clear

    get layout_demo_contract_path(page_transition: "banner"), headers: modern_headers

    assert_response :success
    assert_select "[data-controller='flat-pack--page-transition']", count: 1
  ensure
    RecordingStudio.configuration.layout_page_transition = original
  end

  test "an unknown page_transition falls back to none when that is the config" do
    get layout_demo_contract_path(page_transition: "banner"), headers: modern_headers

    assert_response :success
    assert_not_includes @response.body, "flat-pack--page-transition"
  end

  test "an empty flash renders neither toasts nor inline alerts" do
    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_select ".fp-toast-region", count: 0
    assert_select "main [role=alert]", count: 0
    assert_select "[data-controller='flat-pack--toast']", count: 0
    assert_not_includes @response.body, "Saved the page"
    assert_not_includes @response.body, "Could not save the page"
  end

  private

  def with_html_locale(locale, &)
    previous_locales = I18n.available_locales
    I18n.available_locales = (previous_locales + [locale]).uniq
    I18n.with_locale(locale, &)
  ensure
    I18n.available_locales = previous_locales
    I18n.reload!
  end

  def default_layout_source
    File.read(RecordingStudio::Engine.root.join("app/views/recording_studio/shared/_default_layout.html.erb"))
  end

  def page_nav_button_group_styles(source)
    source[/page_buttons = page_nav_button_group\(\n(.*?)\n  \)/m, 1]
  end

  def assert_medium_page_action(href, text)
    link = css_select("header .fp-button-group-menu__row a[href='#{href}']").find { |node| node.text.squish == text }

    assert link, "missing page action #{text}"
    classes = link["class"].to_s
    assert_includes classes, "fp-control-size-md"
    refute_includes classes, "fp-control-size-sm"
    refute_includes classes, "fp-type-size-sm"
    assert_equal "ghost", link["data-fp-style"]
    assert_select "header .fp-button-group-menu__panel a[href='#{href}']", text: text, count: 1
  end

  def assert_layout_content_reads(source)
    %w[
      title document_title og_title og_description og_type og_url
      subtitle background_image page_width flash_style page_transition
    ].each do |slot|
      assert_includes source, "recording_studio_layout_content(:#{slot})"
    end
  end

  def assert_registered_page_action(href, text)
    assert_select "header .fp-button-group-menu__row a[href='#{href}']", text: text, count: 1
    assert_select "header .fp-button-group-menu__panel a[href='#{href}']", text: text, count: 1
  end

  def assert_default_top_nav
    assert_select(
      "[data-flat-pack-content-scroll=below] header.fp-top-nav" \
      "[data-fp-top-nav-padding=none][data-fp-top-nav-size=lg]",
      count: 1
    )
  end

  def assert_background_image(src)
    assert_select "[data-flat-pack-layout-background='true'].fp-layout-main .fp-backdrop[aria-hidden='true']", count: 1
    assert_select ".fp-backdrop-media img[alt=''][decoding='async'][fetchpriority='low'][src='#{src}']", count: 1
    assert_select ".fp-backdrop-media img[loading]", count: 0
    assert_select ".fp-backdrop-tint", count: 1
  end

  def assert_toast_flash
    assert_select ".fp-toast-region", count: 1
    assert_select ".fp-toast-region [role=status]", text: /Saved the page/, count: 1
    assert_select ".fp-toast-region [role=status]", text: /Could not save the page/, count: 1
    assert_select ".fp-toast-region [data-flat-pack--toast-timeout-value='5000']", count: 2
    assert_select "main [role=alert]", count: 0
  end

  def assert_inline_flash
    assert_select ".fp-toast-region", count: 0
    assert_select "[data-controller='flat-pack--toast']", count: 0
    notice = css_select("main [role=status]").find { |node| node.text.include?("Saved the page") }
    alert = css_select("main [role=alert]").find { |node| node.text.include?("Could not save the page") }

    assert notice
    assert alert
    assert_includes notice["class"], "bg-[var(--alert-success-background-color)]"
    assert_includes alert["class"], "bg-[var(--alert-danger-background-color)]"
  end

  def assert_round_default(selector)
    round = "[data-fp-style=default][class*='button-round-border-radius']"
    assert_select "#{selector}#{round}", count: 1
  end
end
