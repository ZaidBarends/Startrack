class GoogleCalendarSyncRepairJob < ApplicationJob
  queue_as :default

  def perform
    return unless FeatureFlags.enabled?(:google_calendar_sync)

    CalendarEvent.sync_failed_due_for_retry.find_each do |event|
      next unless event.status == "scheduled"

      CalendarEvents::SyncWithGoogle.call(calendar_event: event, action: :update)
    end
  end
end