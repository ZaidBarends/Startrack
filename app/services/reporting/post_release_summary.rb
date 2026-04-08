module Reporting
  class PostReleaseSummary < ApplicationService
    def initialize(account: nil, from: 7.days.ago.to_date, to: Date.current)
      @account = account
      @from = from
      @to = to
    end

    def call
      {
        window: { from: from, to: to },
        account_scope: account.present? ? :single_account : :all_accounts,
        events: event_counts,
        invoices: invoice_metrics,
        contracts: contract_metrics,
        usage_warnings: warning_metrics
      }
    end

    private

    attr_reader :account, :from, :to

    def accounts_scope
      account.present? ? Account.where(id: account.id) : Account.all
    end

    def events_scope
      BusinessEvent.where(account_id: accounts_scope.select(:id)).where(occurred_at: from.beginning_of_day..to.end_of_day)
    end

    def invoices_scope
      Invoice.where(account_id: accounts_scope.select(:id)).where(created_at: from.beginning_of_day..to.end_of_day)
    end

    def contracts_scope
      Contract.where(account_id: accounts_scope.select(:id)).where(created_at: from.beginning_of_day..to.end_of_day)
    end

    def event_counts
      {
        invoice_sent: events_scope.where(event_type: "invoice.sent").count,
        checkout_started: events_scope.where(event_type: "billing.checkout_started").count,
        checkout_completed: events_scope.where(event_type: "billing.checkout_completed").count,
        contract_signed: events_scope.where(event_type: "contract.signed").count,
        recurring_generated: events_scope.where(event_type: "recurring.invoice_generated").count
      }
    end

    def invoice_metrics
      {
        created: invoices_scope.count,
        paid: invoices_scope.where(payment_status: "paid").count,
        overdue: invoices_scope.where(status: "overdue").count,
        collected_amount: invoices_scope.where(payment_status: "paid").sum(:total_amount)
      }
    end

    def contract_metrics
      {
        created: contracts_scope.count,
        signed: contracts_scope.where(status: "signed").count,
        viewed: contracts_scope.where(status: "viewed").count
      }
    end

    def warning_metrics
      {
        soft_limit_overages: events_scope.where(event_type: "limits.overage_detected").count
      }
    end
  end
end