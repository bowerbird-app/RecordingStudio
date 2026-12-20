# frozen_string_literal: true

# Renders the shared layout with a view path that holds only this probe
# directory plus the engine. Host partials under app/views stay out of
# these requests, so tests can render with and without the hooks.
class DefaultLayoutProbeController < ApplicationController
  recording_studio_layout

  PROBE_VIEWS = Rails.root.join("tmp/default_layout_probe")
  FileUtils.mkdir_p(PROBE_VIEWS)
  self.view_paths = [
    PROBE_VIEWS.to_s,
    RecordingStudio::Engine.root.join("app/views").to_s
  ]

  def plain
    render inline: <<~'ERB', layout: true
      <% content_for :title, "Plain title" %>
      <p data-probe-before="<%= lookup_context.exists?("recording_studio/default_layout_before", [], true) %>" data-probe-body-end="<%= lookup_context.exists?("recording_studio/default_layout_body_end", [], true) %>" data-recording-studio-main="true">Main content.</p>
    ERB
  end

  def punctuation
    render inline: <<~'ERB', layout: true
      <% content_for :title, "  Write it like you'd tell a teammate  " %>
      <% content_for :subtitle, "  She'd ship it & move on  " %>
      <p data-recording-studio-main="true">Main content.</p>
    ERB
  end

  def script_title
    render inline: <<~'ERB', layout: true
      <% content_for :title, "  <script>alert(1)</script>  " %>
      <p data-recording-studio-main="true">Main content.</p>
    ERB
  end

  def seo
    render inline: <<~'ERB', layout: true
      <% content_for :title, "Plain title" %>
      <% recording_studio_seo_description("Search snippet") %>
      <p data-recording-studio-main="true">Main content.</p>
    ERB
  end

  def seo_overrides
    render inline: <<~'ERB', layout: true
      <% content_for :title, "Visible heading" %>
      <% content_for :document_title, "Browser tab title" %>
      <% recording_studio_seo_description("Search snippet") %>
      <% content_for :og_title, "Share title" %>
      <% content_for :og_description, "Share description" %>
      <% content_for :og_type, "article" %>
      <% content_for :og_url, "https://example.test/canonical" %>
      <p data-recording-studio-main="true">Main content.</p>
    ERB
  end

  def document_title
    render inline: <<~'ERB', layout: true
      <% content_for :title, "Visible heading" %>
      <% content_for :document_title, "Browser tab title" %>
      <p data-recording-studio-main="true">Main content.</p>
    ERB
  end

  def seo_punctuation
    render inline: <<~'ERB', layout: true
      <% content_for :title, "Visible heading" %>
      <% content_for :document_title, "  Write it like you'd tell a teammate  " %>
      <% content_for :og_title, "  She'd ship it & move on  " %>
      <% content_for :og_description, "  Don't wait & ship  " %>
      <% content_for :og_type, "  article  " %>
      <% content_for :og_url, "  https://example.test/you'd?a=1&b=2  " %>
      <p data-recording-studio-main="true">Main content.</p>
    ERB
  end

  def og_description_only
    render inline: <<~'ERB', layout: true
      <% content_for :title, "Plain title" %>
      <% content_for :og_description, "Share description" %>
      <p data-recording-studio-main="true">Main content.</p>
    ERB
  end

  def loader
    render inline: <<~'ERB', layout: true
      <% content_for :title, "Loader title" %>
      <% content_for :page_transition, params[:page_transition] if params[:page_transition].present? %>
      <% if params[:page_transition_loader] == "slot" %>
        <% content_for :page_transition_loader do %>
          <p data-custom-page-transition-loader="slot">Slot loader</p>
        <% end %>
      <% elsif params[:page_transition_loader] == "helper" %>
        <% recording_studio_page_transition_loader do %>
          <p data-custom-page-transition-loader="helper">Helper loader</p>
        <% end %>
      <% end %>
      <p data-recording-studio-main="true">Main content.</p>
    ERB
  end

  def filled
    render inline: <<~'ERB', layout: true
      <% content_for :title, "Page title" %>
      <% content_for :background_image, "/icon.png" %>
      <% content_for :page_nav_right do %>
        <%= render FlatPack::Button::Component.new(
          text: "New note",
          icon: "plus",
          icon_only: true,
          round: true,
          style: :default,
          size: :sm,
          href: recordings_path
        ) %>
      <% end %>
      <% content_for :body_end do %>
        <%= render FlatPack::Alert::Component.new(description: "From this page.", style: :success) %>
      <% end %>
      <p data-probe-before="<%= lookup_context.exists?("recording_studio/default_layout_before", [], true) %>" data-probe-body-end="<%= lookup_context.exists?("recording_studio/default_layout_body_end", [], true) %>" data-recording-studio-main="true">Main content.</p>
    ERB
  end
end
