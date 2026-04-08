module Invoices
  class GenerateFromSchedule < ApplicationService
    def initialize(schedule:, reference_date: Date.current)
      @schedule = schedule
      @reference_date = reference_date
    end

    def call
      return if schedule.paused? || schedule.ended?
      return if schedule.next_run_on > reference_date
      return if schedule.ends_on.present? && schedule.next_run_on > schedule.ends_on

      period = schedule.next_run_on
      existing_invoice = Invoice.find_by(recurring_invoice_schedule: schedule, generated_for_period: period)
      return existing_invoice if existing_invoice.present?

      source_invoice = schedule.source_invoice
      generated_invoice = nil

      ActiveRecord::Base.transaction do
        generated_invoice = schedule.account.invoices.create!(
          client: source_invoice.client,
          project: source_invoice.project,
          recurring_invoice_schedule: schedule,
          generated_for_period: period,
          number: generated_number(source_invoice, period),
          issue_date: period,
          due_date: period + schedule.payment_terms_days.days,
          status: :draft,
          payment_status: :unpaid,
          currency: source_invoice.currency
        )

        source_invoice.invoice_line_items.find_each do |line_item|
          generated_invoice.invoice_line_items.create!(
            description: line_item.description,
            quantity: line_item.quantity,
            unit_price_amount: line_item.unit_price_amount,
            tax_percent: line_item.tax_percent,
            discount_percent: line_item.discount_percent,
            line_total_amount: line_item.line_total_amount
          )
        end

        generated_invoice.save!

        if schedule.auto_send
          recipient_email = generated_invoice.client&.email
          if recipient_email.present?
            generated_invoice.mark_sent!(recipient_email: recipient_email)
            InvoiceDeliveryJob.perform_later(generated_invoice.id, recipient_email)
          end
        end

        schedule.last_run_at = Time.current
        schedule.advance_next_run!
        schedule.save!
      end

      schedule.account.business_events.create!(
        event_type: "recurring.invoice_generated",
        entity: generated_invoice,
        metadata: {
          recurring_schedule_id: schedule.id,
          generated_for_period: period,
          auto_send: schedule.auto_send
        },
        occurred_at: Time.current
      )

      Limits::UsageTracker.call(account: schedule.account, resource_key: :invoices_monthly)

      generated_invoice
    end

    private

    attr_reader :schedule, :reference_date

    def generated_number(source_invoice, period)
      "#{source_invoice.number}-R#{period.strftime('%Y%m%d')}-#{schedule.id}"
    end
  end
end