# frozen_string_literal: true

require "test_helper"

class DefaultLayoutSecurityTagsTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user(name: "Layout Security Tags")
    sign_in_as(@user)
    @original_forgery_protection = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
  end

  teardown do
    ActionController::Base.allow_forgery_protection = @original_forgery_protection
  end

  test "default layout renders csrf and csp meta tags when the publishable helper is missing" do
    get default_layout_probe_path, headers: modern_headers

    assert_response :success
    assert_select "meta[name='csrf-token']", count: 1
    assert_select "meta[name='csp-nonce']", count: 1
    refute_equal "from-publishable-helper", css_select("meta[name='csrf-token']").first["content"]
    refute_equal "from-publishable-helper", css_select("meta[name='csp-nonce']").first["content"]
  end

  test "publishable helper output is rendered when the helper returns tags" do
    get default_layout_publishable_probe_path, headers: modern_headers

    assert_response :success
    assert_select "meta[name='csrf-token'][content='from-publishable-helper']", count: 1
    assert_select "meta[name='csp-nonce'][content='from-publishable-helper']", count: 1
  end

  test "publishable helper can omit csrf and csp meta tags" do
    get default_layout_publishable_probe_path, params: { security_tags: "omit" }, headers: modern_headers

    assert_response :success
    assert_select "meta[name='csrf-token']", count: 0
    assert_select "meta[name='csp-nonce']", count: 0
  end
end
