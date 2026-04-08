require "test_helper"

class RecurringInvoiceSchedulesFlowTest < ActionDispatch::IntegrationTest
  test "lists recurring schedules" do
    get recurring_invoice_schedules_path

    assert_response :success
    assert_includes response.body, recurring_invoice_schedules(:one).name
  end

  test "creates recurring schedule" do
    assert_difference("RecurringInvoiceSchedule.count", 1) do
      post recurring_invoice_schedules_path, params: {
        recurring_invoice_schedule: {
          source_invoice_id: invoices(:one).id,
          name: "Weekly Work",
          frequency: "weekly",
          interval_count: 1,
          payment_terms_days: 7,
          next_run_on: Date.current,
          status: "active",
          auto_send: false
        }
      }
    end

    assert_redirected_to recurring_invoice_schedules_path
  end

  test "runs and pauses/resumes schedule" do
    schedule = recurring_invoice_schedules(:one)

    assert_difference("Invoice.count", 1) do
      post run_now_recurring_invoice_schedule_path(schedule)
    end

    assert_redirected_to invoice_path(Invoice.order(:id).last)

    patch pause_recurring_invoice_schedule_path(schedule)
    assert_redirected_to recurring_invoice_schedules_path
    assert_equal "paused", schedule.reload.status

    patch resume_recurring_invoice_schedule_path(schedule)
    assert_redirected_to recurring_invoice_schedules_path
    assert_equal "active", schedule.reload.status
  end

  test "run now is blocked when recurring generation feature is disabled" do
    schedule = recurring_invoice_schedules(:one)
    ENV["FEATURE_RECURRING_GENERATION"] = "false"

    assert_no_difference("Invoice.count") do
      post run_now_recurring_invoice_schedule_path(schedule)
    end

    assert_redirected_to recurring_invoice_schedules_path
  ensure
    ENV.delete("FEATURE_RECURRING_GENERATION")
  end
end