# frozen_string_literal: true

class GateDenyDemoController < ApplicationController
  recording_studio_layout

  def show
  end

  def editor
    decision = RecordingStudio::GateDecision.deny(
      redirect_to: demo_location,
      details: demo_display_details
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

  def demo_display_details
    raw = params[:display].to_s
    return if raw.blank?
    return { display: raw } if params[:display_as] == "text"
    return unless %w[auto page].include?(raw)

    { display: raw.to_sym }
  end
end
