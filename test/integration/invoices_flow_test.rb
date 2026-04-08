require "test_helper"
require "csv"

class InvoicesFlowTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  test "lists invoices" do
    get invoices_path

    assert_response :success
    assert_includes response.body, invoices(:one).number
  end

  test "creates invoice" do
    sign_in_admin!

    assert_difference("Invoice.count", 1) do
      post invoices_path, params: {
        invoice: {
          client_id: clients(:one).id,
          project_id: projects(:one).id,
          number: "INV-NEW-1",
          issue_date: Date.current,
          due_date: Date.current + 14,
          status: "sent",
          currency: "USD",
          payment_status: "unpaid"
        }
      }
    end

    invoice = Invoice.find_by!(number: "INV-NEW-1")
    assert_equal "sent", invoice.status
    assert_equal "unpaid", invoice.payment_status
  end

  test "marks invoice paid and unpaid" do
    sign_in_admin!

    invoice = Invoice.create!(
      account: accounts(:one),
      client: clients(:one),
      project: projects(:one),
      number: "INV-MARK-1",
      issue_date: Date.current,
      due_date: Date.current + 7,
      status: "sent",
      payment_status: "unpaid",
      currency: "USD"
    )

    patch mark_paid_invoice_path(invoice)
    assert_redirected_to invoice_path(invoice)
    invoice.reload
    assert_equal "paid", invoice.payment_status
    assert_equal "paid", invoice.status
    assert_not_nil invoice.paid_at

    patch mark_unpaid_invoice_path(invoice)
    assert_redirected_to invoice_path(invoice)
    invoice.reload
    assert_equal "unpaid", invoice.payment_status
    assert_equal "sent", invoice.status
    assert_nil invoice.paid_at
  end

  test "exports invoices csv" do
    sign_in_admin!

    get export_invoices_path(format: :csv)

    assert_response :success
    assert_equal "text/csv; charset=utf-8", response.media_type + "; charset=" + response.charset

    rows = CSV.parse(response.body, headers: true)
    assert_includes rows.headers, "Number"
    assert rows.any? { |row| row["Number"] == invoices(:one).number }
  end

  test "sends invoice and enqueues delivery job" do
    sign_in_admin!

    invoice = invoices(:one)

    assert_enqueued_with(job: InvoiceDeliveryJob, args: [invoice.id, clients(:one).email]) do
      patch send_invoice_invoice_path(invoice)
    end

    assert_redirected_to invoice_path(invoice)
    invoice.reload
    assert_equal "sent", invoice.status
    assert_not_nil invoice.sent_at
    assert_equal clients(:one).email, invoice.last_sent_to

    sent_event = BusinessEvent.recent.find_by(event_type: "invoice.sent", entity: invoice)
    assert_not_nil sent_event
  end

  test "downloads invoice pdf" do
    get download_pdf_invoice_path(invoices(:one))

    assert_response :success
    assert_equal "application/pdf", response.media_type
    assert response.body.start_with?("%PDF")
  end

  test "public invoice view marks invoice viewed" do
    invoice = invoices(:one)

    post request_otp_public_invoice_path(invoice.public_token), params: { recipient_email: "invoice.viewer@example.test" }
    assert_redirected_to public_invoice_path(invoice.public_token)
    code = response.headers["X-Debug-Otp"]
    assert code.present?

    patch verify_otp_public_invoice_path(invoice.public_token), params: {
      recipient_email: "invoice.viewer@example.test",
      otp_code: code
    }
    assert_redirected_to public_invoice_path(invoice.public_token)

    assert_difference("BusinessEvent.count", 1) do
      get public_invoice_path(invoice.public_token)
    end

    assert_response :success
    invoice.reload
    assert_not_nil invoice.viewed_at
    assert_equal "viewed", invoice.status
  end

  private

  def sign_in_admin!
    Rack::Attack.cache.store.clear

    post web_admin_session_path, params: {
      email: users(:one).email,
      password: "Password12345!"
    }

    assert_redirected_to web_admin_root_path
  end
end
