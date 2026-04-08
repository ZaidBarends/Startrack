module CalendarEvents
  class SyncWithGoogle < ApplicationService
    def initialize(calendar_event:, action:)
      @calendar_event = calendar_event
      @action = action.to_sym
    end

    def call
      return unless FeatureFlags.enabled?(:google_calendar_sync)

      connection = calendar_event.account.google_calendar_connection
      return if connection.blank? || !connection.sync_enabled?

      perform_sync_with_retry(connection)
    rescue StandardError => error
      calendar_event.mark_sync_failure!(error.message)
      nil
    end

    private

    attr_reader :calendar_event, :action

    def perform_sync_with_retry(connection)
      Integrations::GoogleCalendar::TokenRefresher.call(connection: connection) if connection.token_expired?

      api_client = Integrations::GoogleCalendar::ApiClient.new(connection: connection)

      case action
      when :create
        google_event_id = api_client.create_event(payload)
        calendar_event.update!(google_event_id: google_event_id)
      when :update
        if calendar_event.google_event_id.present?
          api_client.update_event(google_event_id: calendar_event.google_event_id, payload: payload)
        else
          google_event_id = api_client.create_event(payload)
          calendar_event.update!(google_event_id: google_event_id)
        end
      when :delete
        api_client.delete_event(google_event_id: calendar_event.google_event_id) if calendar_event.google_event_id.present?
      end

      calendar_event.mark_sync_success!
      connection.update!(last_synced_at: Time.current, last_sync_error: nil)
    rescue Integrations::GoogleCalendar::ApiClient::UnauthorizedError
      Integrations::GoogleCalendar::TokenRefresher.call(connection: connection)
      retry
    rescue StandardError => error
      connection.update!(last_sync_error: error.message)
      raise
    end

    def payload
      {
        summary: calendar_event.title,
        description: calendar_event.description,
        start: {
          dateTime: calendar_event.start_at.iso8601,
          timeZone: Time.zone.name
        },
        end: {
          dateTime: calendar_event.end_at.iso8601,
          timeZone: Time.zone.name
        }
      }
    end
  end
end