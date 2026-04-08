class CalendarController < ApplicationController
  before_action :require_user_authentication!
  before_action :ensure_calendar_feature_enabled!

  def show
    @google_connection = current_account.google_calendar_connection
  end

  private

  def ensure_calendar_feature_enabled!
    return if feature_enabled?(:calendar)

    redirect_to dashboard_path, alert: "Calendar is currently disabled for your workspace."
  end
end