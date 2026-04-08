class Exports::FinancialsWorkbook
  def initialize(account:, snapshots:, from_date:, to_date:, include_all: true)
    @account = account
    @snapshots = snapshots
    @from_date = from_date
    @to_date = to_date
    @include_all = include_all
  end

  def render
    output = StringIO.new
    workbook = WriteXLSX.new(output)
    
    # Create worksheets
    create_kpi_snapshots_sheet(workbook)
    create_financial_summary_sheet(workbook)
    create_kpi_trends_sheet(workbook)
    create_at_risk_sheet(workbook)
    create_revenue_chart_sheet(workbook)
    
    workbook.close
    output.string
  end

  private

  def create_kpi_snapshots_sheet(workbook)
    worksheet = workbook.add_worksheet("KPI Snapshots")
    
    # Headers
    headers = ["Snapshot Date", "Revenue (ZAR)", "Outstanding (ZAR)", "Expenses (ZAR)", "Profit (ZAR)", "Overdue Invoices", "Unsigned Contracts"]
    headers.each_with_index { |header, col| worksheet.write(0, col, header) }
    
    # Data
    @snapshots.each_with_index do |snapshot, row|
      worksheet.write(row + 1, 0, snapshot.snapshot_on.to_s)
      worksheet.write(row + 1, 1, snapshot.revenue_amount.to_f)
      worksheet.write(row + 1, 2, snapshot.outstanding_amount.to_f)
      worksheet.write(row + 1, 3, snapshot.expenses_amount.to_f)
      worksheet.write(row + 1, 4, snapshot.profit_amount.to_f)
      worksheet.write(row + 1, 5, snapshot.overdue_invoices_count)
      worksheet.write(row + 1, 6, snapshot.unsigned_contracts_count)
    end
    
    # Set column widths
    worksheet.set_column("A:A", 15)
    worksheet.set_column("B:F", 18)
    worksheet.set_column("G:G", 20)
  end

  def create_financial_summary_sheet(workbook)
    worksheet = workbook.add_worksheet("Financial Summary")
    
    # Calculate totals
    total_revenue = @snapshots.sum(:revenue_amount)
    total_outstanding = @snapshots.sum(:outstanding_amount)
    total_expenses = @snapshots.sum(:expenses_amount)
    total_profit = @snapshots.sum(:profit_amount)
    avg_overdue = @snapshots.average(:overdue_invoices_count).to_f.round(2)
    avg_unsigned = @snapshots.average(:unsigned_contracts_count).to_f.round(2)
    
    # Headers
    worksheet.write(0, 0, "Metric")
    worksheet.write(0, 1, "Value")
    
    # Data
    worksheet.write(1, 0, "Total Paid Revenue")
    worksheet.write(1, 1, total_revenue)
    
    worksheet.write(2, 0, "Total Outstanding")
    worksheet.write(2, 1, total_outstanding)
    
    worksheet.write(3, 0, "Total Expenses")
    worksheet.write(3, 1, total_expenses)
    
    worksheet.write(4, 0, "Total Profit")
    worksheet.write(4, 1, total_profit)
    
    worksheet.write(5, 0, "Avg Overdue Invoices")
    worksheet.write(5, 1, avg_overdue)
    
    worksheet.write(6, 0, "Avg Unsigned Contracts")
    worksheet.write(6, 1, avg_unsigned)
    
    # Set column widths
    worksheet.set_column("A:A", 25)
    worksheet.set_column("B:B", 18)
  end

  def create_kpi_trends_sheet(workbook)
    worksheet = workbook.add_worksheet("KPI Trends")
    
    # Headers
    headers = ["Date", "Revenue", "Outstanding", "Expenses", "Profit"]
    headers.each_with_index { |header, col| worksheet.write(0, col, header) }
    
    # Data
    @snapshots.each_with_index do |snapshot, row|
      worksheet.write(row + 1, 0, snapshot.snapshot_on.to_s)
      worksheet.write(row + 1, 1, snapshot.revenue_amount.to_f)
      worksheet.write(row + 1, 2, snapshot.outstanding_amount.to_f)
      worksheet.write(row + 1, 3, snapshot.expenses_amount.to_f)
      worksheet.write(row + 1, 4, snapshot.profit_amount.to_f)
    end
    
    # Set column widths
    worksheet.set_column("A:A", 15)
    worksheet.set_column("B:E", 18)
  end

  def create_at_risk_sheet(workbook)
    worksheet = workbook.add_worksheet("At-Risk Indicators")
    
    # Calculate averages
    avg_overdue = @snapshots.average(:overdue_invoices_count).to_f.round(2)
    avg_unsigned = @snapshots.average(:unsigned_contracts_count).to_f.round(2)
    max_overdue = @snapshots.maximum(:overdue_invoices_count)
    max_unsigned = @snapshots.maximum(:unsigned_contracts_count)
    
    # Headers
    worksheet.write(0, 0, "Indicator")
    worksheet.write(0, 1, "Value")
    
    # Data
    worksheet.write(1, 0, "Current Overdue Invoices")
    worksheet.write(1, 1, @account.invoices.where("due_date < ?", Date.current).where(payment_status: ["unpaid", "partial"]).count)
    
    worksheet.write(2, 0, "Average Overdue Invoices")
    worksheet.write(2, 1, avg_overdue)
    
    worksheet.write(3, 0, "Max Overdue Invoices")
    worksheet.write(3, 1, max_overdue)
    
    worksheet.write(5, 0, "Current Unsigned Contracts")
    worksheet.write(5, 1, @account.contracts.where(status: ["sent", "viewed"]).count)
    
    worksheet.write(6, 0, "Average Unsigned Contracts")
    worksheet.write(6, 1, avg_unsigned)
    
    worksheet.write(7, 0, "Max Unsigned Contracts")
    worksheet.write(7, 1, max_unsigned)
    
    # Set column widths
    worksheet.set_column("A:A", 30)
    worksheet.set_column("B:B", 20)
  end

  def create_revenue_chart_sheet(workbook)
    # Charts are a future enhancement
    # Keep the worksheet empty for now to avoid WriteXLSX chart API compatibility issues
  end
end
