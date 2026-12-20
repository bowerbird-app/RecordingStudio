# frozen_string_literal: true

require "test_helper"

class DefaultLayoutSeoTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(name: "Layout SEO")
    sign_in_as(@user)
  end

  test "pages without the new slots keep the current title and open graph output" do
    get default_layout_probe_seo_path, headers: modern_headers

    assert_response :success
    assert_select "h1", text: "Plain title", count: 1
    assert_select "title", text: "Plain title", count: 1
    assert_select "meta[name='description'][content='Search snippet']", count: 1
    assert_select "meta[property='og:description'][content='Search snippet']", count: 1
    assert_select "meta[property='og:title'][content='Plain title']", count: 1
    assert_select "meta[property='og:type'][content='website']", count: 1
    assert_select "meta[property='og:url'][content='#{request.original_url}']", count: 1
    assert_equal 1, response.body.scan("<title>").size
    assert_equal 1, response.body.scan("property=\"og:title\"").size
    assert_equal 1, response.body.scan("property=\"og:type\"").size
    assert_equal 1, response.body.scan("property=\"og:url\"").size
    assert_equal 1, response.body.scan("property=\"og:description\"").size
    assert_equal 1, response.body.scan("name=\"description\"").size
  end

  test "a page with no description still omits description tags" do
    get default_layout_probe_path, headers: modern_headers

    assert_response :success
    assert_select "title", text: "Plain title", count: 1
    assert_select "meta[name='description']", count: 0
    assert_select "meta[property='og:description']", count: 0
    assert_select "meta[property='og:title'][content='Plain title']", count: 1
    assert_select "meta[property='og:type'][content='website']", count: 1
    assert_select "meta[property='og:url'][content='#{request.original_url}']", count: 1
  end

  test "document_title overrides the tab title and leaves the visible heading" do
    get default_layout_probe_document_title_path, headers: modern_headers

    assert_response :success
    assert_select "h1", text: "Visible heading", count: 1
    assert_select "title", text: "Browser tab title", count: 1
    assert_select "meta[property='og:title'][content='Browser tab title']", count: 1
    refute_includes css_select("h1").first.text, "Browser tab title"
  end

  test "each open graph override works and meta description stays on seo_description" do
    get default_layout_probe_seo_overrides_path, headers: modern_headers

    assert_response :success
    assert_select "h1", text: "Visible heading", count: 1
    assert_select "title", text: "Browser tab title", count: 1
    assert_select "meta[name='description'][content='Search snippet']", count: 1
    assert_select "meta[property='og:description'][content='Share description']", count: 1
    assert_select "meta[property='og:title'][content='Share title']", count: 1
    assert_select "meta[property='og:type'][content='article']", count: 1
    assert_select "meta[property='og:url'][content='https://example.test/canonical']", count: 1
    assert_select "meta[name='description'][content='Share description']", count: 0
    assert_select "meta[property='og:description'][content='Search snippet']", count: 0
    assert_equal 1, response.body.scan("<title>").size
    assert_equal 1, response.body.scan("name=\"description\"").size
    assert_equal 1, response.body.scan("property=\"og:description\"").size
    assert_equal 1, response.body.scan("property=\"og:title\"").size
    assert_equal 1, response.body.scan("property=\"og:type\"").size
    assert_equal 1, response.body.scan("property=\"og:url\"").size
  end

  test "og_description alone emits og:description and omits meta description" do
    get default_layout_probe_og_description_only_path, headers: modern_headers

    assert_response :success
    assert_select "meta[name='description']", count: 0
    assert_select "meta[property='og:description'][content='Share description']", count: 1
    assert_select "title", text: "Plain title", count: 1
  end

  test "apostrophes and ampersands in the new slots are not escaped twice" do
    document_title = "Write it like you'd tell a teammate"
    og_title = "She'd ship it & move on"
    og_description = "Don't wait & ship"
    og_url = "https://example.test/you'd?a=1&b=2"

    get default_layout_probe_seo_punctuation_path, headers: modern_headers

    assert_response :success
    assert_select "h1", text: "Visible heading", count: 1
    assert_select "title", text: document_title, count: 1
    assert_equal og_title, meta_content("og:title")
    assert_equal og_description, meta_content("og:description")
    assert_equal "article", meta_content("og:type")
    assert_equal og_url, meta_content("og:url")
    assert_not_includes css_select("title").first.text, "&#39;"
    assert_not_includes meta_content("og:title"), "&#39;"
    assert_not_includes meta_content("og:title"), "&amp;"
    assert_not_includes meta_content("og:description"), "&#39;"
    assert_not_includes meta_content("og:description"), "&amp;"
    refute_includes response.body, "&amp;#39;"
    refute_includes response.body, "&amp;amp;"
    assert_select "title", count: 1
    assert_select "meta[property='og:title']", count: 1
    assert_select "meta[property='og:description']", count: 1
    assert_select "meta[property='og:type']", count: 1
    assert_select "meta[property='og:url']", count: 1
  end

  private

  def meta_content(property)
    css_select("meta[property='#{property}']").first["content"]
  end
end
