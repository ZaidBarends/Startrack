module Integrations
  module GoogleCalendar
    class ImportEvents < ApplicationService
      def initialize(account:, from:, to:)
        @account = account
        @from = from
        @to = to
      end

      def call
        connection = account.google_calendar_connection
        return 0 if connection.blank? || !connection.sync_enabled?

        TokenRefresher.call(connection: connection) if connection.token_expired?

        events = ApiClient.new(connection: connection).list_events(time_min: from, time_max: to)
        imported_count = 0

        CalendarEvent.transaction do
          events.each do |event|
            next if event["status"] == "cancelled"

            start_at = parse_google_time(event.dig("start", "dateTime"), event.dig("start", "date"))
            end_at = parse_google_time(event.dig("end", "dateTime"), event.dig("end", "date"))
            next if start_at.blank? || end_at.blank?

            local_event = account.calendar_events.find_or_initialize_by(google_event_id: event["id"])

            if skip_import_for_local_conflict?(local_event)
              local_event.update!(
                sync_status: "failed",
                sync_error: "manual_import_conflict_local_wins",
                next_sync_retry_at: 30.minutes.from_now
              )
              next
            end

            next if local_event.task_id.present?

            local_event.assign_attributes(
              user: connection.user,
              title: event["summary"].presence || "Google Calendar Event",
              description: event["description"],
              event_type: "custom",
              status: "scheduled",
              start_at: start_at,
              end_at: end_at,
              sync_status: "synced",
              sync_error: nil,
              sync_attempts_count: 0,
              next_sync_retry_at: nil,
              last_synced_at: Time.current
            )

            imported_count += 1 if local_event.save
          end
        end

        connection.update!(last_synced_at: Time.current, last_sync_error: nil)
        imported_count
      rescue StandardError => error
        connection&.update(last_sync_error: error.message)
        raise
      end

      private

      attr_reader :account, :from, :to

      def parse_google_time(datetime_value, date_value)
        return Time.zone.parse(datetime_value) if datetime_value.present?
        return Date.parse(date_value).beginning_of_day if date_value.present?

        nil
      rescue ArgumentError
        nil
      end

      def skip_import_for_local_conflict?(local_event)
        return false unless local_event.persisted?
        return false if local_event.last_synced_at.blank?

        local_event.updated_at > local_event.last_synced_at
      end
    end
  end
end