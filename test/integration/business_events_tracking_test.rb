require "test_helper"

class BusinessEventsTrackingTest < ActionDispatch::IntegrationTest
  test "tracks invoice created event" do
    sign_in_owner!

    assert_difference("BusinessEvent.count", 1) do
      post invoices_path, params: {
        invoice: {
          client_id: clients(:one).id,
          project_id: projects(:one).id,
          number: "INV-EVENT-1",
          issue_date: Date.current,
          due_date: Date.current + 7,
          status: "draft",
          currency: "USD",
          payment_status: "unpaid"
        }
      }
    end

    event = BusinessEvent.recent.first
    assert_equal "invoice.created", event.event_type
    assert_equal "Invoice", event.entity_type
    assert_equal "INV-EVENT-1", event.metadata["number"]
    assert_equal "invoices", event.metadata["controller"]
    assert_equal "create", event.metadata["action"]
  end

  test "tracks invoice payment state transitions" do
    sign_in_owner!

    invoice = Invoice.create!(
      account: accounts(:one),
      client: clients(:one),
      project: projects(:one),
      number: "INV-EVENT-2",
      issue_date: Date.current,
      due_date: Date.current + 7,
      status: "sent",
      payment_status: "unpaid",
      currency: "USD"
    )

    assert_difference("BusinessEvent.count", 1) do
      patch mark_paid_invoice_path(invoice)
    end

    paid_event = BusinessEvent.recent.first
    assert_equal "invoice.marked_paid", paid_event.event_type
    assert_equal "unpaid", paid_event.metadata["previous_payment_status"]
    assert_equal "paid", paid_event.metadata["payment_status"]

    assert_difference("BusinessEvent.count", 1) do
      patch mark_unpaid_invoice_path(invoice)
    end

    unpaid_event = BusinessEvent.recent.first
    assert_equal "invoice.marked_unpaid", unpaid_event.event_type
    assert_equal "paid", unpaid_event.metadata["previous_payment_status"]
    assert_equal "unpaid", unpaid_event.metadata["payment_status"]
  end

  private

  def sign_in_owner!
    post sign_in_path, params: {
      email: users(:one).email,
      password: "Password12345!"
    }

    assert_redirected_to dashboard_path
  end
end