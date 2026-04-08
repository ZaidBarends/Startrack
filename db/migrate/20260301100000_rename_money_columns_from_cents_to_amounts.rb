class RenameMoneyColumnsFromCentsToAmounts < ActiveRecord::Migration[8.0]
  def up
    rename_column :invoices, :subtotal_cents, :subtotal_amount
    rename_column :invoices, :tax_cents, :tax_amount
    rename_column :invoices, :discount_cents, :discount_amount
    rename_column :invoices, :total_cents, :total_amount

    rename_column :invoice_line_items, :unit_price_cents, :unit_price_amount
    rename_column :invoice_line_items, :line_total_cents, :line_total_amount

    rename_column :expenses, :amount_cents, :amount
    rename_column :projects, :budget_cents, :budget_amount

    rename_column :daily_kpi_snapshots, :revenue_cents, :revenue_amount
    rename_column :daily_kpi_snapshots, :outstanding_cents, :outstanding_amount
    rename_column :daily_kpi_snapshots, :expenses_cents, :expenses_amount
    rename_column :daily_kpi_snapshots, :profit_cents, :profit_amount
  end

  def down
    rename_column :daily_kpi_snapshots, :profit_amount, :profit_cents
    rename_column :daily_kpi_snapshots, :expenses_amount, :expenses_cents
    rename_column :daily_kpi_snapshots, :outstanding_amount, :outstanding_cents
    rename_column :daily_kpi_snapshots, :revenue_amount, :revenue_cents

    rename_column :projects, :budget_amount, :budget_cents
    rename_column :expenses, :amount, :amount_cents

    rename_column :invoice_line_items, :line_total_amount, :line_total_cents
    rename_column :invoice_line_items, :unit_price_amount, :unit_price_cents

    rename_column :invoices, :total_amount, :total_cents
    rename_column :invoices, :discount_amount, :discount_cents
    rename_column :invoices, :tax_amount, :tax_cents
    rename_column :invoices, :subtotal_amount, :subtotal_cents
  end
end
