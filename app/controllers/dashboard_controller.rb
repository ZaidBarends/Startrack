class DashboardController < ApplicationController
  before_action :require_user_authentication!

  def index
    limits_policy = Limits::Policy.new(account: current_account)

    # Only fetch data for visible widgets
    if current_user.widget_visible?("financial")
      paid_invoices = current_account.invoices.where(payment_status: "paid")
      outstanding_invoices = current_account.invoices.where(payment_status: ["unpaid", "partial"])

      @revenue_amount = paid_invoices.sum(:total_amount)
      @outstanding_amount = outstanding_invoices.sum(:total_amount)
      @expenses_amount = current_account.expenses.sum(:amount)
      @profit_amount = @revenue_amount - @expenses_amount
    end

    if current_user.widget_visible?("at_risk")
      @overdue_count = current_account.invoices.where("due_date < ?", Date.current).where(payment_status: ["unpaid", "partial"]).count
      @unsigned_contracts_count = current_account.contracts.where(status: ["sent", "viewed"]).count
    end

    if current_user.widget_visible?("soft_limits")
      @soft_limit_warnings = feature_enabled?(:soft_limit_nudges) ? limits_policy.overages : []
    end

    if current_user.widget_visible?("usage")
      @usage_metrics = limits_policy.usage
    end

    if current_user.widget_visible?("kpi_trends")
      current_snapshot = Reporting::DailyKpiRollup.call(account: current_account, snapshot_on: Date.current)
      previous_snapshot = current_account.daily_kpi_snapshots.find_by(snapshot_on: Date.current - 30.days)

      @kpi_trends = {
        revenue: percentage_change(current_snapshot.revenue_amount, previous_snapshot&.revenue_amount),
        profit: percentage_change(current_snapshot.profit_amount, previous_snapshot&.profit_amount),
        outstanding: percentage_change(current_snapshot.outstanding_amount, previous_snapshot&.outstanding_amount),
        overdue_invoices: percentage_change(current_snapshot.overdue_invoices_count, previous_snapshot&.overdue_invoices_count)
      }
    end
  end

  def export_financials
    from_date = parsed_date(params[:from]) || Date.current.beginning_of_month
    to_date = parsed_date(params[:to]) || Date.current
    include_all = params[:include_all] == "true"

    snapshots = current_account.daily_kpi_snapshots.where(snapshot_on: from_date..to_date).order(:snapshot_on)

    workbook = Exports::FinancialsWorkbook.new(account: current_account, snapshots:, from_date:, to_date:, include_all:)
    file_content = workbook.render

    send_data file_content,
      type: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
      filename: "financial-report-#{from_date}-to-#{to_date}.xlsx"
  end

  private

  def percentage_change(current_value, previous_value)
    return nil if previous_value.blank? || previous_value.to_f.zero?

    (((current_value.to_f - previous_value.to_f) / previous_value.to_f) * 100).round(2)
  end

  def parsed_date(value)
    return nil if value.blank?

    Date.parse(value)
  rescue ArgumentError
    nil
  end
end