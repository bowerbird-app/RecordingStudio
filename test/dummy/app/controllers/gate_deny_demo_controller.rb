# frozen_string_literal: true

class GateDenyDemoController < ApplicationController
  recording_studio_layout

  def show
  end

  def editor
    decision = RecordingStudio::GateDecision.deny(
      redirect_to: demo_location,
      details: demo_details
    )
    recording_studio_deny(decision.redirect_to, decision: decision)
  end

  def plans
  end

  private

  def demo_location
    case params[:place].to_s
    when "outside" then "https://evil.example/phish"
    when "scheme" then "//evil.example/phish"
    when "script" then "javascript:alert(1)"
    when "same" then "#{request.base_url}#{gate_deny_plans_path}"
    when "blank" then nil
    else gate_deny_plans_path
    end
  end

  def demo_details
    [demo_display_details, demo_copy_details].compact.reduce({}, :merge).presence
  end

  def demo_display_details
    raw = params[:display].to_s
    return if raw.blank?
    return { display: raw } if params[:display_as] == "text"
    return unless %w[auto page].include?(raw)

    { display: raw.to_sym }
  end

  def demo_copy_details
    COPY.fetch(params[:copy].to_s, nil)
  end

  COPY = {
    "fields" => {
      title: "Upgrade to use embargoes",
      subtitle: "Embargoes are on the Pro plan.",
      button: "See plans"
    },
    "blank" => { title: "  ", subtitle: "", button: nil },
    "unknown" => { title: 1, subtitle: ["nope"], button: { label: "See plans" } },
    "markup" => {
      title: "<script>alert(1)</script>",
      subtitle: "Still plain text.",
      button: "See plans"
    },
    "custom" => {
      partial: "gate_deny_demo/upgrade_prompt",
      title: "Embargoes are a paid extra",
      subtitle: "Turn them on from your plan.",
      button: "Look at plans"
    },
    "partial_only" => { partial: "gate_deny_demo/upgrade_prompt" },
    "partial_dot" => { partial: "../secrets/steal" },
    "partial_slash" => { partial: "/etc/passwd" },
    "partial_blank" => { partial: " " },
    "partial_number" => { partial: 3 }
  }.freeze
  private_constant :COPY
end
