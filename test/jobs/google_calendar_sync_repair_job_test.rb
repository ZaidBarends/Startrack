require "test_helper"

class GoogleCalendarSyncRepairJobTest < ActiveJob::TestCase
  test "does nothing when google sync feature disabled" do
    with_feature_flag_override("google_calendar_sync", false) do
      original_call = CalendarEvents::SyncWithGoogle.method(:call)
      call_count = 0
      CalendarEvents::SyncWithGoogle.singleton_class.define_method(:call) do |calendar_event:, action:|
        call_count += 1
      end

      begin
        GoogleCalendarSyncRepairJob.perform_now
      ensure
        CalendarEvents::SyncWithGoogle.singleton_class.define_method(:call, original_call)
      end

      assert_equal 0, call_count
    end
  end

  test "retries only failed scheduled events that are due for retry" do
    account = accounts(:one)

    due_event = CalendarEvent.create!(
      account: account,
      title: "Due retry",
      event_type: "custom",
      status: "scheduled",
      start_at: Time.current + 1.day,
      end_at: Time.current + 1.day + 1.hour,
      sync_status: "failed",
      next_sync_retry_at: 5.minutes.ago
    )

    CalendarEvent.create!(
      account: account,
      title: "Not due",
      event_type: "custom",
      status: "scheduled",
      start_at: Time.current + 2.days,
      end_at: Time.current + 2.days + 1.hour,
      sync_status: "failed",
      next_sync_retry_at: 1.hour.from_now
    )

    CalendarEvent.create!(
      account: account,
      title: "Cancelled failed",
      event_type: "custom",
      status: "cancelled",
      start_at: Time.current + 3.days,
      end_at: Time.current + 3.days + 1.hour,
      sync_status: "failed",
      next_sync_retry_at: 5.minutes.ago
    )

    retried = []
    original_call = CalendarEvents::SyncWithGoogle.method(:call)
    CalendarEvents::SyncWithGoogle.singleton_class.define_method(:call) do |calendar_event:, action:|
      retried << [calendar_event.id, action]
      nil
    end

    begin
      GoogleCalendarSyncRepairJob.perform_now
    ensure
      CalendarEvents::SyncWithGoogle.singleton_class.define_method(:call, original_call)
    end

    assert_equal [[due_event.id, :update]], retried
  end

  private

  def with_feature_flag_override(key, value)
    env_key = "FEATURE_#{key.upcase}"
    previous = ENV[env_key]
    ENV[env_key] = value.to_s
    yield
  ensure
    previous.nil? ? ENV.delete(env_key) : ENV[env_key] = previous
  end
end