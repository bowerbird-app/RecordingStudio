# frozen_string_literal: true

require "active_support/concern"
require "uri"

module RecordingStudio
  # Controller helper for a gate deny. Included on ActionController::Base.
  #
  #   recording_studio_deny(decision.redirect_to, decision: decision)
  #
  # A request with no Turbo-Frame header redirects to location, or returns 403
  # when location is blank. A frame request with display :auto renders
  # recording_studio/gates/_denied inside that frame, status 200.
  # Display :page, with a same-origin location, renders a document whose
  # turbo-visit-control meta tells Turbo to reload the action as a full page.
  # That reload has no frame header, so it takes the redirect above.
  module GateDeny
    extend ActiveSupport::Concern

    def recording_studio_deny(location, decision: nil)
      frame_id = recording_studio_gate_deny_frame_id
      return recording_studio_deny_on_page(location) if frame_id.nil?

      recording_studio_deny_in_frame(location, decision, frame_id)
    end

    private

    def recording_studio_deny_on_page(location)
      return head :forbidden if location.blank?

      redirect_to location
    end

    def recording_studio_deny_in_frame(location, decision, frame_id)
      safe_location = recording_studio_same_origin_location(location)
      if recording_studio_gate_deny_breakout?(decision, safe_location)
        recording_studio_render_gate_deny_breakout
      else
        recording_studio_render_gate_deny_panel(frame_id, safe_location)
      end
    end

    def recording_studio_gate_deny_breakout?(decision, safe_location)
      recording_studio_gate_deny_display(decision) == :page && safe_location.present?
    end

    def recording_studio_render_gate_deny_breakout
      render template: "recording_studio/gates/breakout",
             layout: false,
             status: :ok,
             content_type: "text/html"
    end

    def recording_studio_render_gate_deny_panel(frame_id, location)
      render template: "recording_studio/gates/denied_frame",
             layout: false,
             status: :ok,
             content_type: "text/html",
             locals: { frame_id: frame_id, location: location }
    end

    def recording_studio_gate_deny_frame_id
      frame_id = request.headers["Turbo-Frame"].to_s.strip
      return if frame_id.blank? || frame_id == "_top"

      frame_id
    end

    def recording_studio_gate_deny_display(decision)
      override = recording_studio_gate_deny_display_name(decision&.details&.dig(:display))
      override || RecordingStudio.configuration.gate_deny_display
    end

    def recording_studio_gate_deny_display_name(value)
      return unless value.is_a?(String) || value.is_a?(Symbol)

      name = value.to_s.strip.to_sym
      name if RecordingStudio::Configuration::GATE_DENY_DISPLAYS.include?(name)
    end

    def recording_studio_same_origin_location(location)
      return unless location.is_a?(String)

      text = location.strip
      return if text.empty?

      uri = URI.parse(text)
      text if recording_studio_same_origin_uri?(uri, text)
    rescue URI::InvalidURIError
      nil
    end

    def recording_studio_same_origin_uri?(uri, text)
      return false if recording_studio_forbidden_scheme?(uri)
      return recording_studio_path_location?(text) if uri.host.nil?

      recording_studio_same_host?(uri)
    end

    def recording_studio_forbidden_scheme?(uri)
      uri.scheme.present? && !%w[http https].include?(uri.scheme.downcase)
    end

    def recording_studio_path_location?(text)
      text.start_with?("/") && !text.start_with?("//")
    end

    def recording_studio_same_host?(uri)
      return false unless uri.host.casecmp?(request.host)

      uri.port.nil? || uri.port == request.port
    end
  end
end
