require "csv"

class InvoicesController < ApplicationController
  before_action :set_invoice, only: [:show, :edit, :update, :destroy, :mark_paid, :mark_unpaid, :send_invoice, :download_pdf, :start_checkout]
  before_action :require_admin_role!, only: [:export, :create, :update, :destroy, :mark_paid, :mark_unpaid, :send_invoice, :start_checkout]

  def index
    @invoices = current_account.invoices.includes(:client, :project).order(issue_date: :desc)
  end

  def export
    invoices = current_account.invoices.includes(:client, :project, :invoice_line_items).order(issue_date: :desc)
    csv_data = CSV.generate(headers: true) do |csv|
      csv << [
        "Number",
        "Client",
        "Project",
        "Issue Date",
        "Due Date",
        "Status",
        "Payment Status",
        "Currency",
        "Subtotal",
        "Tax",
        "Discount",
        "Total",
        "Paid At",
        "Line Item Count",
        "Line Item Descriptions"
      ]

      invoices.each do |invoice|
        csv << [
          invoice.number,
          invoice.client&.name,
          invoice.project&.title,
          invoice.issue_date,
          invoice.due_date,
          invoice.status,
          invoice.payment_status,
          invoice.currency,
          invoice.subtotal_amount,
          invoice.tax_amount,
          invoice.discount_amount,
          invoice.total_amount,
          invoice.paid_at,
          invoice.invoice_line_items.size,
          invoice.invoice_line_items.map(&:description).join(" | ")
        ]
      end
    end

    send_data csv_data,
      type: "text/csv; charset=utf-8",
      filename: "invoices-#{Date.current}.csv"
  end

  def show
  end

  def new
    @invoice = current_account.invoices.new(
      issue_date: Date.current,
      due_date: Date.current + 14.days,
      status: :draft,
      payment_status: :unpaid,
      currency: "ZAR"
    )
    @invoice.invoice_line_items.build
  end

  def create
    @invoice = current_account.invoices.new(invoice_params)

    if @invoice.save
      track_business_event!(
        event_type: "invoice.created",
        entity: @invoice,
        metadata: {
          number: @invoice.number,
          status: @invoice.status,
          payment_status: @invoice.payment_status,
          total_amount: @invoice.total_amount
        }
      )
      apply_soft_limit_warning!(:invoices_monthly)
      redirect_to @invoice, notice: "Invoice created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @invoice.invoice_line_items.build if @invoice.invoice_line_items.empty?
  end

  def update
    if @invoice.update(invoice_params)
      track_business_event!(
        event_type: "invoice.updated",
        entity: @invoice,
        metadata: {
          number: @invoice.number,
          status: @invoice.status,
          payment_status: @invoice.payment_status,
          total_amount: @invoice.total_amount
        }
      )
      redirect_to @invoice, notice: "Invoice updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    deleted_invoice_id = @invoice.id
    deleted_invoice_number = @invoice.number

    @invoice.destroy
    track_business_event!(
      event_type: "invoice.deleted",
      metadata: {
        invoice_id: deleted_invoice_id,
        number: deleted_invoice_number
      }
    )
    redirect_to invoices_path, notice: "Invoice deleted successfully."
  end

  def mark_paid
    previous_payment_status = @invoice.payment_status
    @invoice.update!(payment_status: :paid, status: :paid, paid_at: Time.current)
    track_business_event!(
      event_type: "invoice.marked_paid",
      entity: @invoice,
      metadata: {
        number: @invoice.number,
        previous_payment_status: previous_payment_status,
        payment_status: @invoice.payment_status,
        total_amount: @invoice.total_amount
      }
    )
    redirect_to @invoice, notice: "Invoice marked as paid."
  end

  def mark_unpaid
    previous_payment_status = @invoice.payment_status
    @invoice.update!(payment_status: :unpaid, paid_at: nil)
    @invoice.update!(status: :sent) if @invoice.status == "paid"
    track_business_event!(
      event_type: "invoice.marked_unpaid",
      entity: @invoice,
      metadata: {
        number: @invoice.number,
        previous_payment_status: previous_payment_status,
        payment_status: @invoice.payment_status,
        total_amount: @invoice.total_amount
      }
    )
    redirect_to @invoice, notice: "Invoice marked as unpaid."
  end

  def send_invoice
    recipient_email = params[:recipient_email].presence || @invoice.client&.email

    if recipient_email.blank?
      redirect_to @invoice, alert: "Invoice could not be sent because client email is missing."
      return
    end

    @invoice.mark_sent!(recipient_email: recipient_email)
    InvoiceDeliveryJob.perform_later(@invoice.id, recipient_email)

    track_business_event!(
      event_type: "invoice.sent",
      entity: @invoice,
      metadata: {
        number: @invoice.number,
        recipient_email: recipient_email,
        sent_at: @invoice.sent_at
      }
    )

    redirect_to @invoice, notice: "Invoice sent successfully."
  end

  def download_pdf
    send_data(
      Invoices::PdfDocument.call(invoice: @invoice),
      type: "application/pdf",
      disposition: "attachment",
      filename: "invoice-#{@invoice.number}.pdf"
    )
  end

  def start_checkout
    unless feature_enabled?(:payfast_payments)
      redirect_to @invoice, alert: "Online payments are currently unavailable."
      return
    end

    if @invoice.payment_paid?
      redirect_to @invoice, alert: "Invoice is already paid."
      return
    end

    checkout_session = Billing::CreateInvoiceCheckoutSession.call(
      account: current_account,
      invoice: @invoice,
      success_url: "#{request.base_url}#{invoice_path(@invoice)}?checkout=success",
      cancel_url: "#{request.base_url}#{invoice_path(@invoice)}?checkout=cancelled",
      notify_url: payfast_webhooks_url
    )

    @invoice.update!(provider_checkout_id: checkout_session.id)

    track_business_event!(
      event_type: "billing.checkout_started",
      entity: @invoice,
      metadata: {
        number: @invoice.number,
        provider: "payfast",
        provider_checkout_id: checkout_session.id
      }
    )

    redirect_to checkout_session.url, allow_other_host: true
  rescue KeyError => e
    redirect_to @invoice, alert: "PayFast is not configured: #{e.message}"
  rescue StandardError => e
    redirect_to @invoice, alert: "Unable to start checkout: #{e.message}"
  end

  private

  def require_admin_role!
    authorize_role!(minimum_role: :admin, area: "invoices")
  end

  def set_invoice
    @invoice = current_account.invoices.find(params[:id])
  end

  def invoice_params
    params.expect(invoice: [
      :client_id,
      :project_id,
      :number,
      :issue_date,
      :due_date,
      :status,
      :currency,
      :subtotal_amount,
      :tax_amount,
      :discount_amount,
      :total_amount,
      :payment_status,
      :paid_at,
      invoice_line_items_attributes: [:id, :description, :quantity, :unit_price_amount, :tax_percent, :discount_percent, :line_total_amount, :_destroy]
    ])
  end
end
