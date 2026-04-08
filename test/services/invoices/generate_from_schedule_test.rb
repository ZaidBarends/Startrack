require "test_helper"

module Invoices
  class GenerateFromScheduleTest < ActiveSupport::TestCase
    include ActiveJob::TestHelper

    test "generates recurring invoice from schedule" do
      schedule = recurring_invoice_schedules(:one)
      period = schedule.next_run_on

      assert_difference("Invoice.count", 1) do
        generated_invoice = Invoices::GenerateFromSchedule.call(schedule: schedule)

        assert_not_nil generated_invoice
        assert_equal schedule.id, generated_invoice.recurring_invoice_schedule_id
        assert_equal period, generated_invoice.generated_for_period
      end

      schedule.reload
      assert_not_nil schedule.last_run_at
      assert schedule.next_run_on > Date.current
    end

    test "does not generate duplicate invoice for same period" do
      schedule = recurring_invoice_schedules(:one)

      first = Invoices::GenerateFromSchedule.call(schedule: schedule)
      schedule.update!(next_run_on: first.generated_for_period)

      assert_no_difference("Invoice.count") do
        second = Invoices::GenerateFromSchedule.call(schedule: schedule)
        assert_equal first.id, second.id
      end
    end
  end
end