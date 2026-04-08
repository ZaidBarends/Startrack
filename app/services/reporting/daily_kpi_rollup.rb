module Reporting
  class DailyKpiRollup < Reporting::BaseService
    def initialize(account:, snapshot_on: Date.current)
      super(account: account)
      @snapshot_on = snapshot_on
    end

    def call
      paid_invoices = account.invoices.where(payment_status: "paid")
      outstanding_invoices = account.invoices.where(payment_status: ["unpaid", "partial"])

      revenue_amount = paid_invoices.sum(:total_amount)
      outstanding_amount = outstanding_invoices.sum(:total_amount)
      expenses_amount = account.expenses.sum(:amount)
      profit_amount = revenue_amount - expenses_amount

      overdue_invoices_count = account.invoices
        .where("due_date < ?", snapshot_on)
        .where(payment_status: ["unpaid", "partial"])
        .count

      unsigned_contracts_count = account.contracts.where(status: ["sent", "viewed"]).count

      snapshot = account.daily_kpi_snapshots.find_or_initialize_by(snapshot_on: snapshot_on)
      snapshot.assign_attributes(
        revenue_amount: revenue_amount,
        outstanding_amount: outstanding_amount,
        expenses_amount: expenses_amount,
        profit_amount: profit_amount,
        overdue_invoices_count: overdue_invoices_count,
        unsigned_contracts_count: unsigned_contracts_count
      )
      snapshot.save!

      snapshot
    end

    private

    attr_reader :snapshot_on
  end
end