class HomeController < ApplicationController
  layout "application"

  def index
    return unless current_user.present?

    redirect_to dashboard_path
  end
end