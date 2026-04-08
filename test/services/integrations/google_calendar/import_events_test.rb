require "test_helper"

module Integrations
  module GoogleCalendar
    class ImportEventsTest < ActiveSupport::TestCase
      test "manual import keeps local edits when conflict detected" do
        account = accounts(:one)
        connection = google_calendar_connections(:one)

        local_event = account.calendar_events.create!(
          title: "Local Edited Event",
          event_type: "custom",
          status: "scheduled",
          start_at: Time.current + 2.days,
          end_at: Time.current + 2.days + 1.hour,
          google_event_id: "g_conflict_1",
          sync_status: "synced",
          last_synced_at: 2.hours.ago
        )
        local_event.update_column(:updated_at, 1.hour.ago)

        expected_start = Time.current.beginning_of_day
        expected_end = Time.current.end_of_day + 7.days
        api_client = Object.new
        api_client.define_singleton_method(:list_events) do |time_min:, time_max:|
          raise "unexpected time_min" unless time_min.to_i == expected_start.to_i
          raise "unexpected time_max" unless time_max.to_i == expected_end.to_i

          [
            {
              "id" => "g_conflict_1",
              "summary" => "Google Version",
              "description" => "Google changed",
              "start" => { "dateTime" => (Time.current + 3.days).iso8601 },
              "end" => { "dateTime" => (Time.current + 3.days + 1.hour).iso8601 }
            }
          ]
        end

        original_api_new = Integrations::GoogleCalendar::ApiClient.method(:new)
        original_refresh_call = Integrations::GoogleCalendar::TokenRefresher.method(:call)
        Integrations::GoogleCalendar::ApiClient.singleton_class.define_method(:new) { |connection:| api_client }
        Integrations::GoogleCalendar::TokenRefresher.singleton_class.define_method(:call) { |connection:| connection }

        begin
          imported = ImportEvents.call(
            account: account,
            from: Time.current.beginning_of_day,
            to: Time.current.end_of_day + 7.days
          )

          assert_equal 0, imported
        ensure
          Integrations::GoogleCalendar::ApiClient.singleton_class.define_method(:new, original_api_new)
          Integrations::GoogleCalendar::TokenRefresher.singleton_class.define_method(:call, original_refresh_call)
        end

        local_event.reload
        assert_equal "Local Edited Event", local_event.title
        assert_equal "failed", local_event.sync_status
        assert_equal "manual_import_conflict_local_wins", local_event.sync_error
      end

      test "manual import does not overwrite task-linked event" do
        account = accounts(:one)
        connection = google_calendar_connections(:one)
        task = tasks(:one)

        task_event = account.calendar_events.create!(
          title: "Task Linked Event",
          event_type: "task",
          status: "scheduled",
          start_at: Time.current + 1.day,
          end_at: Time.current + 1.day + 1.hour,
          task: task,
          google_event_id: "g_task_1",
          sync_status: "synced",
          last_synced_at: 3.hours.ago
        )

        expected_start = Time.current.beginning_of_day
        expected_end = Time.current.end_of_day + 7.days
        api_client = Object.new
        api_client.define_singleton_method(:list_events) do |time_min:, time_max:|
          raise "unexpected time_min" unless time_min.to_i == expected_start.to_i
          raise "unexpected time_max" unless time_max.to_i == expected_end.to_i

          [
            {
              "id" => "g_task_1",
              "summary" => "Google Task Event",
              "description" => "Google changed task event",
              "start" => { "dateTime" => (Time.current + 4.days).iso8601 },
              "end" => { "dateTime" => (Time.current + 4.days + 2.hours).iso8601 }
            }
          ]
        end

        original_api_new = Integrations::GoogleCalendar::ApiClient.method(:new)
        original_refresh_call = Integrations::GoogleCalendar::TokenRefresher.method(:call)
        Integrations::GoogleCalendar::ApiClient.singleton_class.define_method(:new) { |connection:| api_client }
        Integrations::GoogleCalendar::TokenRefresher.singleton_class.define_method(:call) { |connection:| connection }

        begin
          imported = ImportEvents.call(
            account: account,
            from: Time.current.beginning_of_day,
            to: Time.current.end_of_day + 7.days
          )

          assert_equal 0, imported
        ensure
          Integrations::GoogleCalendar::ApiClient.singleton_class.define_method(:new, original_api_new)
          Integrations::GoogleCalendar::TokenRefresher.singleton_class.define_method(:call, original_refresh_call)
        end

        task_event.reload
        assert_equal "Task Linked Event", task_event.title
        assert_equal "task", task_event.event_type
      end
    end
  end
end