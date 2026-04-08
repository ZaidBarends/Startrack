class ConvertMoneyColumnsToDecimalAmounts < ActiveRecord::Migration[8.0]
  def up
    change_column_default :invoices, :currency, from: "USD", to: "ZAR"

    convert_to_decimal(:invoices, :subtotal_cents)
    convert_to_decimal(:invoices, :tax_cents)
    convert_to_decimal(:invoices, :discount_cents)
    convert_to_decimal(:invoices, :total_cents)

    convert_to_decimal(:invoice_line_items, :unit_price_cents)
    convert_to_decimal(:invoice_line_items, :line_total_cents)

    convert_to_decimal(:expenses, :amount_cents)
    convert_to_decimal(:projects, :budget_cents)

    convert_to_decimal(:daily_kpi_snapshots, :revenue_cents)
    convert_to_decimal(:daily_kpi_snapshots, :outstanding_cents)
    convert_to_decimal(:daily_kpi_snapshots, :expenses_cents)
    convert_to_decimal(:daily_kpi_snapshots, :profit_cents)
  end

  def down
    change_column_default :invoices, :currency, from: "ZAR", to: "USD"

    convert_to_integer_cents(:invoices, :subtotal_cents)
    convert_to_integer_cents(:invoices, :tax_cents)
    convert_to_integer_cents(:invoices, :discount_cents)
    convert_to_integer_cents(:invoices, :total_cents)

    convert_to_integer_cents(:invoice_line_items, :unit_price_cents)
    convert_to_integer_cents(:invoice_line_items, :line_total_cents)

    convert_to_integer_cents(:expenses, :amount_cents)
    convert_to_integer_cents(:projects, :budget_cents)

    convert_to_integer_cents(:daily_kpi_snapshots, :revenue_cents)
    convert_to_integer_cents(:daily_kpi_snapshots, :outstanding_cents)
    convert_to_integer_cents(:daily_kpi_snapshots, :expenses_cents)
    convert_to_integer_cents(:daily_kpi_snapshots, :profit_cents)
  end

  private

  def convert_to_decimal(table, column)
    change_column table,
                  column,
                  :decimal,
                  precision: 12,
                  scale: 2,
                  null: false,
                  default: 0,
                  using: "(#{column}::numeric / 100.0)"
  end

  def convert_to_integer_cents(table, column)
    change_column table,
                  column,
                  :integer,
                  null: false,
                  default: 0,
                  using: "ROUND(#{column}::numeric * 100)"
  end
end
