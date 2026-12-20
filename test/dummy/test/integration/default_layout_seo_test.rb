# frozen_string_literal: true

require_relative "../test_helper"

class DefaultLayoutSeoDemoTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(name: "Layout SEO Demo")
    sign_in_as(@user)
  end

  test "layout demo keeps the current open graph tags when no override slots are set" do
    get layout_demo_path, headers: modern_headers

    assert_response :success
    assert_select "title", text: "Default Layout Demo", count: 1
    assert_select "h1", text: "Default Layout Demo", count: 1
    assert_select "meta[property='og:title'][content='Default Layout Demo']", count: 1
    assert_select "meta[property='og:type'][content='website']", count: 1
    assert_select "meta[name='description'][content*='SEO']", count: 1
    assert_select "meta[property='og:description'][content*='SEO']", count: 1
  end

  test "probe overrides change the tab title and open graph tags without changing the heading" do
    get default_layout_probe_seo_overrides_path, headers: modern_headers

    assert_response :success
    assert_select "h1", text: "Visible heading", count: 1
    assert_select "title", text: "Browser tab title", count: 1
    assert_select "meta[property='og:title'][content='Share title']", count: 1
    assert_select "meta[property='og:type'][content='article']", count: 1
    assert_select "meta[property='og:url'][content='https://example.test/canonical']", count: 1
    assert_select "meta[name='description'][content='Search snippet']", count: 1
    assert_select "meta[property='og:description'][content='Share description']", count: 1
  end
end
