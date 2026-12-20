# frozen_string_literal: true

require "test_helper"

class LayoutHelperTest < ActionView::TestCase
  include RecordingStudio::LayoutHelper

  def test_page_nav_back_row_is_flatpack_not_a_core_helper
    refute_respond_to self, :recording_studio_page_nav
  end

  def test_recording_studio_page_nav_left_sets_slot_and_returns_nil
    result = recording_studio_page_nav_left { tag.a("Studio", href: "/") }

    assert_nil result
    assert_includes content_for(:page_nav_left), "Studio"
    assert_includes content_for(:page_nav_left), 'href="/"'
  end

  def test_recording_studio_page_nav_left_after_sets_slot_and_returns_nil
    result = recording_studio_page_nav_left_after { tag.a("Open notes", href: "/notes") }

    assert_nil result
    assert_includes content_for(:page_nav_left_after), "Open notes"
    assert_includes content_for(:page_nav_left_after), 'href="/notes"'
  end

  def test_recording_studio_page_nav_right_sets_slot_and_returns_nil
    result = recording_studio_page_nav_right { tag.a("New note", href: "/notes/new") }

    assert_nil result
    assert_includes content_for(:page_nav_right), "New note"
    assert_includes content_for(:page_nav_right), 'href="/notes/new"'
  end

  def test_recording_studio_page_transition_loader_sets_slot_and_returns_nil
    result = recording_studio_page_transition_loader { tag.p("Still working") }

    assert_nil result
    assert_includes content_for(:page_transition_loader), "Still working"
  end

  def test_default_layout_head_sets_head_slot_content
    default_layout_head { tag.meta(name: "demo", content: "1") }

    assert_includes content_for(:head), "name=\"demo\""
  end

  def test_recording_studio_seo_description_sets_slot
    recording_studio_seo_description("Test description for SEO")

    assert_equal "Test description for SEO", content_for(:seo_description)
  end

  def test_recording_studio_background_image_sets_slot_and_returns_nil
    result = recording_studio_background_image("/icon.png")

    assert_nil result
    assert_equal "/icon.png", content_for(:background_image)
  end

  def test_recording_studio_background_image_skips_a_blank_url
    result = recording_studio_background_image(" ")

    assert_nil result
    assert_predicate content_for(:background_image), :blank?
  end

  def test_recording_studio_page_width_sets_slot_and_returns_nil
    %i[narrow wide full].each do |width|
      result = recording_studio_page_width(width)

      assert_nil result
      assert_includes content_for(:page_width), width.to_s
    end
  end

  def test_recording_studio_page_width_skips_a_blank_width
    result = recording_studio_page_width(" ")

    assert_nil result
    assert_predicate content_for(:page_width), :blank?
  end

  def test_recording_studio_flash_style_sets_slot_and_returns_nil
    result = recording_studio_flash_style(:inline)

    assert_nil result
    assert_equal "inline", content_for(:flash_style)
  end

  def test_recording_studio_flash_style_skips_a_blank_style
    result = recording_studio_flash_style(" ")

    assert_nil result
    assert_predicate content_for(:flash_style), :blank?
  end

  def test_recording_studio_layout_content_strips_and_stays_html_safe
    content_for(:title, "  Write it like you'd tell a teammate  ")
    content_for(:subtitle, "  She'd ship it & move on  ")

    title = recording_studio_layout_content(:title)
    subtitle = recording_studio_layout_content(:subtitle)

    assert_predicate title, :html_safe?
    assert_predicate subtitle, :html_safe?
    assert_equal ERB::Util.html_escape("Write it like you'd tell a teammate"), title
    assert_equal ERB::Util.html_escape("She'd ship it & move on"), subtitle
    assert_equal title, ERB::Util.html_escape(title)
    assert_equal subtitle, ERB::Util.html_escape(subtitle)
    refute_includes subtitle, "&amp;amp;"
  end

  def test_recording_studio_layout_content_is_nil_when_the_slot_is_blank
    assert_nil recording_studio_layout_content(:title)

    content_for(:title, "   ")

    assert_nil recording_studio_layout_content(:title)
  end

  def test_recording_studio_layout_content_keeps_a_plain_script_string_escaped
    content_for(:title, "<script>alert(1)</script>")

    title = recording_studio_layout_content(:title)

    assert_predicate title, :html_safe?
    assert_equal ERB::Util.html_escape("<script>alert(1)</script>"), title
    refute_includes title, "<script>"
    assert_equal title, ERB::Util.html_escape(title)
  end

  def test_recording_studio_html_attributes_for_the_default_locale
    I18n.with_locale(:en) do
      attributes = recording_studio_html_attributes

      assert_includes attributes, 'lang="en"'
      assert_includes attributes, 'dir="ltr"'
      assert_includes attributes, 'data-theme="rounded"'
    end
  end

  def test_recording_studio_html_attributes_writes_bcp47_lang
    with_html_locale(:pt_BR) do
      assert_includes recording_studio_html_attributes, 'lang="pt-BR"'
      assert_includes recording_studio_html_attributes, 'dir="ltr"'
    end

    with_html_locale(:"pt-BR") do
      assert_includes recording_studio_html_attributes, 'lang="pt-BR"'
    end
  end

  def test_recording_studio_html_attributes_keeps_only_ltr_rtl_and_auto
    with_html_locale(:ar) do
      I18n.backend.store_translations(:ar, recording_studio: { direction: "rtl" })
      assert_includes recording_studio_html_attributes, 'dir="rtl"'

      I18n.backend.store_translations(:ar, recording_studio: { direction: "auto" })
      assert_includes recording_studio_html_attributes, 'dir="auto"'

      I18n.backend.store_translations(:ar, recording_studio: { direction: "sideways" })
      assert_includes recording_studio_html_attributes, 'dir="ltr"'
    end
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
end
