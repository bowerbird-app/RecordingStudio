class LayoutDemoController < ApplicationController
  recording_studio_layout

  def show
  end

  def hooks
  end

  # Anchor only. Flatpack supplies the close label. Nothing is registered.
  def chrome_defaults
  end

  def contract
    flash.now[:notice] = "Saved the page"
    flash.now[:alert] = "Could not save the page"
    @layout_flash_style = params[:flash_style]
    @layout_page_transition = params[:page_transition]
    @layout_page_transition_loader = params[:page_transition_loader]
    render :show
  end

  def page_nav_right
  end

  def page_nav_content_for
  end

  def page_nav_both
  end

  def page_nav_left
  end

  def page_nav_left_content_for
  end

  def page_nav_left_with_back
  end

  def page_nav_left_after
  end

  def page_nav_left_after_with_back
  end

  def background_image
  end

  def default_background
  end

  def background_content_for
  end

  def page_width_narrow
  end

  def page_width_full
  end
end
