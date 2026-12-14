# frozen_string_literal: true

require "test_helper"

class DefaultLayoutHooksTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(name: "Layout Hooks")
    sign_in_as(@user)
  end

  teardown do
    remove_probe_partials
  end

  test "default layout reads the before partial before slots and body end after the page" do
    source = File.read(RecordingStudio::Engine.root.join("app/views/recording_studio/shared/_default_layout.html.erb"))

    before_hook = source.index('capture { render "recording_studio/default_layout_before" }')
    title_read = source.index("recording_studio_layout_content(:title)")
    nav_read = source.index("content_for(:page_nav_right)")
    doctype = source.index("<!DOCTYPE html>")
    page_layout = source.index("FlatPack::PageLayout::Component")
    body_end_partial = source.index('render("recording_studio/default_layout_body_end")')
    body_end_slot = source.index("yield :body_end")
    body_close = source.index("</body>")

    assert before_hook < title_read
    assert before_hook < nav_read
    assert nav_read < doctype
    assert page_layout < body_end_partial
    assert body_end_partial < body_end_slot
    assert body_end_slot < body_close
  end

  test "neither host partial leaves the layout output unchanged" do
    remove_probe_partials
    get default_layout_probe_path, headers: modern_headers
    bare = response.body

    assert_response :success
    assert_select(
      "p[data-probe-before='false'][data-probe-body-end='false'][data-recording-studio-main='true']",
      count: 1
    )
    assert_select "title", text: "Plain title"
    assert_select "[data-flat-pack-layout-background]", count: 0
    assert_select "header a", text: "Notes", count: 0
    refute_includes bare, "BEFORE_PARTIAL_LEAK"
    refute_includes bare, "After the page."
    refute_includes bare, "From this page."
    assert_match(/\A<!DOCTYPE html>/, bare)

    write_probe_partials(before: "", body_end: "")
    get default_layout_probe_path, headers: modern_headers

    assert_equal layout_chrome(bare), layout_chrome(response.body)

    get layout_demo_path, headers: modern_headers
    show = response.body

    assert_equal leading_markup(bare), leading_markup(show)
    assert_equal after_main(bare), after_main(show)
    refute_includes show, "This sits after the page."
    refute_includes show, "This one comes from the page."
    assert_select "[data-flat-pack-layout-background]", count: 0
  end

  test "before partial fills empty slots and its own output is discarded" do
    write_probe_partials(before: host_before_partial, body_end: host_body_end_partial)
    get default_layout_probe_path, headers: modern_headers

    assert_response :success
    assert_select "p[data-probe-before='true'][data-probe-body-end='true']", count: 1
    assert_select "title", text: "Plain title"
    assert_background_image "/layout-backdrop.svg"
    assert_select "header .fp-top-nav__right a", text: "Notes", count: 1
    refute_includes response.body, "BEFORE_PARTIAL_LEAK"
    assert_match(/\A<!DOCTYPE html>/, response.body)

    body = response.body
    assert_operator body.index("Main content."), :<, body.index("After the page.")
    assert_operator body.index("After the page."), :<, body.index("</body>")
    refute_includes body.split("<body", 2).first, "After the page."
    assert_equal 1, body.scan("After the page.").size
  end

  test "page slots win or compose and body end renders after the page" do
    write_probe_partials(before: host_before_partial, body_end: host_body_end_partial)
    get default_layout_probe_filled_path, headers: modern_headers

    assert_response :success
    assert_select "p[data-probe-before='true'][data-probe-body-end='true']", count: 1
    assert_select "title", text: "Page title"
    assert_background_image "/icon.png"
    assert_select ".fp-backdrop-media img[src='/layout-backdrop.svg']", count: 0
    assert_select "header .fp-top-nav__right a[aria-label='New note']", count: 1
    assert_select "header .fp-top-nav__right a", text: "Notes", count: 1

    right = css_select("header .fp-top-nav__right").first.to_html
    assert_operator right.index("New note"), :<, right.index("Notes")

    body = response.body
    main = body.index("Main content.")
    partial_end = body.index("After the page.")
    page_end = body.index("From this page.")
    close = body.index("</body>")

    assert_operator main, :<, partial_end
    assert_operator partial_end, :<, page_end
    assert_operator page_end, :<, close
    head = body.split("<body", 2).first
    refute_includes head, "After the page."
    refute_includes head, "From this page."
    refute_includes body, "BEFORE_PARTIAL_LEAK"
    assert_match(/\A<!DOCTYPE html>/, body)
  end

  private

  def host_before_partial
    <<~ERB
      BEFORE_PARTIAL_LEAK
      <% content_for :title, "Host title" unless content_for?(:title) %>
      <% content_for :background_image, "/layout-backdrop.svg" unless content_for?(:background_image) %>
      <% content_for :page_nav_right do %>
        <%= render FlatPack::Button::Component.new(
          text: "Notes",
          style: :ghost,
          size: :sm,
          href: recordings_path
        ) %>
      <% end %>
    ERB
  end

  def host_body_end_partial
    <<~ERB
      <%= render FlatPack::Alert::Component.new(description: "After the page.", style: :info) %>
    ERB
  end

  def probe_partial_root
    Rails.root.join("tmp/default_layout_probe/recording_studio")
  end

  def write_probe_partials(before: nil, body_end: nil)
    FileUtils.mkdir_p(probe_partial_root)
    write_probe_partial("_default_layout_before.html.erb", before)
    write_probe_partial("_default_layout_body_end.html.erb", body_end)
    clear_probe_cache
  end

  def write_probe_partial(name, contents)
    path = probe_partial_root.join(name)
    if contents.nil?
      FileUtils.rm_f(path)
    else
      File.write(path, contents)
    end
  end

  def remove_probe_partials
    FileUtils.rm_f(probe_partial_root.join("_default_layout_before.html.erb"))
    FileUtils.rm_f(probe_partial_root.join("_default_layout_body_end.html.erb"))
    clear_probe_cache if defined?(DefaultLayoutProbeController)
  end

  def clear_probe_cache
    DefaultLayoutProbeController.view_paths.each do |resolver|
      resolver.clear_cache if resolver.respond_to?(:clear_cache)
    end
  end

  def leading_markup(body)
    body[0...body.index("<!DOCTYPE html>")]
  end

  def after_main(body)
    body[body.rindex("</main>")...body.index("</body>")]
  end

  def layout_chrome(body)
    body
      .gsub(/content="[a-f0-9]+"/, 'content="NONCE"')
      .gsub(/data-probe-before="(?:true|false)"/, 'data-probe-before="x"')
      .gsub(/data-probe-body-end="(?:true|false)"/, 'data-probe-body-end="x"')
  end

  def assert_background_image(src)
    assert_select "[data-flat-pack-layout-background='true'] .fp-backdrop[aria-hidden='true']", count: 1
    assert_select ".fp-backdrop-media img[alt=''][decoding='async'][fetchpriority='low'][src='#{src}']", count: 1
    assert_select ".fp-backdrop-media img[loading]", count: 0
  end
end
