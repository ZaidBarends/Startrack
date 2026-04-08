require "test_helper"

class CalendarEventTest < ActiveSupport::TestCase
  test "task events require a task" do
    event = CalendarEvent.new(
      account: accounts(:one),
      title: "Task Event",
      event_type: "task",
      status: "scheduled",
      start_at: Time.current,
      end_at: 1.hour.from_now,
      sync_status: "pending"
    )

    assert_not event.valid?
    assert_includes event.errors[:task_id], "is required for task events"
  end

  test "end_at must be after start_at" do
    event = CalendarEvent.new(
      account: accounts(:one),
      title: "Invalid Event",
      event_type: "custom",
      status: "scheduled",
      start_at: Time.current,
      end_at: 1.hour.ago,
      sync_status: "pending"
    )

    assert_not event.valid?
    assert_includes event.errors[:end_at], "must be after start time"
  end
end