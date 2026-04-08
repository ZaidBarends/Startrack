require "test_helper"

class RecurringInvoiceScheduleTest < ActiveSupport::TestCase
  test "is valid with required fields" do
    schedule = recurring_invoice_schedules(:one)

    assert schedule.valid?
  end

  test "advances next run date monthly" do
    schedule = recurring_invoice_schedules(:one)
    current_date = schedule.next_run_on

    schedule.advance_next_run!

    assert_equal(current_date >> 1, schedule.next_run_on)
  end

  test "advances next run date weekly" do
    schedule = recurring_invoice_schedules(:one)
    schedule.frequency = "weekly"
    schedule.interval_count = 2
    current_date = schedule.next_run_on

    schedule.advance_next_run!

    assert_equal(current_date + 2.weeks, schedule.next_run_on)
  end
end