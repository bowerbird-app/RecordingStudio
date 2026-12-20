# frozen_string_literal: true

module RecordingStudio
  module LayoutHelper
    def default_layout_head(&)
      content_for(:head, &) if block_given?
      nil
    end

    def recording_studio_page_nav_left(&)
      content_for(:page_nav_left, &) if block_given?
      nil
    end

    def recording_studio_page_nav_left_after(&)
      content_for(:page_nav_left_after, &) if block_given?
      nil
    end

    def recording_studio_page_nav_right(&)
      content_for(:page_nav_right, &) if block_given?
      nil
    end

    def recording_studio_page_transition_loader(&)
      content_for(:page_transition_loader, &) if block_given?
      nil
    end

    def recording_studio_seo_description(text)
      content_for(:seo_description, text) if text.present?
      nil
    end

    def recording_studio_default_background_image
      configured =
        if RecordingStudio.configuration.respond_to?(:default_background_image)
          RecordingStudio.configuration.default_background_image
        else
          RecordingStudio::DEFAULT_BACKGROUND_IMAGE
        end

      configured.to_s.strip.presence
    end

    def recording_studio_background_image(url = :default)
      image = background_image_source(url)
      content_for(:background_image, image) if image.present?
      nil
    end

    def recording_studio_page_width(width)
      content_for(:page_width, width.to_s) if width.present?
      nil
    end

    def recording_studio_flash_style(style)
      content_for(:flash_style, style.to_s) if style.present?
      nil
    end

    # content_for escapes on store and returns a SafeBuffer. String#strip
    # drops that flag, so a later escape turns &#39; into &amp;#39; and
    # &amp; into &amp;amp;. Re-mark the stripped slot safe only because
    # it came from content_for. A blank slot is nil.
    def recording_studio_layout_content(slot)
      stripped = content_for(slot).to_s.strip
      return if stripped.empty?

      stripped.html_safe
    end

    # lang is I18n.locale in BCP 47 form (pt_BR becomes pt-BR).
    # dir is recording_studio.direction. Only ltr, rtl, and auto are kept.
    # A missing key or any other value is ltr. data-theme stays rounded.
    def recording_studio_html_attributes
      tag.attributes(
        lang: I18n.locale.to_s.tr("_", "-"),
        dir: recording_studio_html_direction,
        data: { theme: "rounded" }
      )
    end

    private

    def recording_studio_html_direction
      return "ltr" unless I18n.exists?("recording_studio.direction")

      direction = I18n.t("recording_studio.direction").to_s.strip
      %w[ltr rtl auto].include?(direction) ? direction : "ltr"
    end

    def background_image_source(url)
      case url
      when nil, false
        nil
      when true, :default
        recording_studio_default_background_image
      else
        url.is_a?(String) ? url.strip.presence : nil
      end
    end
  end
end
