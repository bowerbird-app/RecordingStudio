# frozen_string_literal: true

# Renders the shared layout with a stand-in for
# RecordingStudioPublishable's publishable_document_security_tags helper.
# The helper is defined only on this controller, so other layout probes
# still take the default CSRF and CSP path.
class DefaultLayoutPublishableProbeController < ApplicationController
  recording_studio_layout

  helper_method :publishable_document_security_tags

  def show
    render inline: <<~'ERB', layout: true
      <% content_for :title, "Plain title" %>
      <p data-recording-studio-main="true">Main content.</p>
    ERB
  end

  def publishable_document_security_tags
    return "".html_safe if params[:security_tags] == "omit"

    helpers.safe_join(
      [
        helpers.tag.meta(name: "csrf-token", content: "from-publishable-helper"),
        helpers.tag.meta(name: "csp-nonce", content: "from-publishable-helper")
      ],
      "\n"
    )
  end
end
