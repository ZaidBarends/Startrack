class InvoiceDeliveryJob < ApplicationJob
  queue_as :default

  def perform(invoice_id, recipient_email)
    invoice = Invoice.find(invoice_id)
    InvoiceMailer.with(invoice: invoice, recipient_email: recipient_email).invoice_sent.deliver_now
  end
end