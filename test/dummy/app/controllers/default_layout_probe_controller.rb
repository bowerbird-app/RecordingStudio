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
