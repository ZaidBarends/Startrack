module Backfills
  class InitializeLifecycleFields < ApplicationService
    def initialize(account: nil, reference_date: Date.current)
      @account = account
      @reference_date = reference_date
    end

    def call
      {
        contracts_updated: backfill_contracts,
        invoices_updated: backfill_invoices,
        events_created: emit_summary_event
      }
    end

    private

    attr_reader :account, :reference_date

    def accounts_scope
      account.present? ? Account.where(id: account.id) : Account.all
    end

    def backfill_contracts
      updated_count = 0

      accounts_scope.find_each do |workspace|
        workspace.contracts.find_each do |contract|
          updates = {}

          normalized_status = normalized_contract_status(contract)
          updates[:status] = normalized_status if normalized_status.present? && contract.status != normalized_status

          next if updates.empty?

          contract.update_columns(updates.merge(updated_at: Time.current))
          updated_count += 1
        end
      end

      updated_count
    end

    def backfill_invoices
      updated_count = 0

      accounts_scope.find_each do |workspace|
        workspace.invoices.find_each do |invoice|
          updates = {}

          updates[:public_token] = SecureRandom.hex(16) if invoice.public_token.blank?

          normalized_payment_status = normalized_invoice_payment_status(invoice)
          if normalized_payment_status.present? && invoice.payment_status != normalized_payment_status
            updates[:payment_status] = normalized_payment_status
          end

          normalized_status = normalized_invoice_status(invoice)
          updates[:status] = normalized_status if normalized_status.present? && invoice.status != normalized_status

          next if updates.empty?

          invoice.update_columns(updates.merge(updated_at: Time.current))
          updated_count += 1
        end
      end

      updated_count
    end

    def normalized_contract_status(contract)
      return "signed" if contract.signed_at.present?
      return "declined" if contract.declined_at.present?
      return "expired" if contract.expires_at.present? && contract.expires_at < reference_date
      return "viewed" if contract.viewed_at.present? && contract.status.in?(%w[draft sent viewed])
      return "sent" if contract.sent_at.present? && contract.status == "draft"

      nil
    end

    def normalized_invoice_payment_status(invoice)
      return "paid" if invoice.paid_at.present? || invoice.status == "paid"

      nil
    end

    def normalized_invoice_status(invoice)
      return "paid" if invoice.paid_at.present? || invoice.payment_status == "paid"
      return "viewed" if invoice.viewed_at.present? && invoice.status.in?(%w[draft sent viewed])
      return "sent" if invoice.sent_at.present? && invoice.status == "draft"

      if invoice.due_date.present? && invoice.due_date < reference_date && invoice.payment_status.in?(["unpaid", "partial"])
        return "overdue"
      end

      nil
    end

    def emit_summary_event
      accounts_scope.sum do |workspace|
        workspace.business_events.create!(
          event_type: "phase8.lifecycle_backfill_completed",
          metadata: {
            account_id: workspace.id,
            reference_date: reference_date,
            scoped_backfill: account.present?
          },
          occurred_at: Time.current
        )
        1
      end
    end
  end
end