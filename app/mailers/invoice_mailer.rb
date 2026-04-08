class InvoiceMailer < ApplicationMailer
  def invoice_sent
    @invoice = params[:invoice]
    recipient_email = params[:recipient_email]

    attachments["invoice-#{@invoice.number}.pdf"] = {
      mime_type: "application/pdf",
      content: Invoices::PdfDocument.call(invoice: @invoice)
    }

    mail(to: recipient_email, subject: "Invoice #{@invoice.number} from #{@invoice.account.name}")
  end
end