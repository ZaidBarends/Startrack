class GoogleCalendarTokenRefreshJob < ApplicationJob
  queue_as :default

  def perform
    return unless FeatureFlags.enabled?(:google_calendar_sync)

    GoogleCalendarConnection.sync_enabled.expiring_soon.find_each do |connection|
      Integrations::GoogleCalendar::TokenRefresher.call(connection: connection)
    end
  end
end