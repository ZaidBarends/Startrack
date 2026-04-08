class AddRecurringInvoiceSchedules < ActiveRecord::Migration[8.0]
  def change
    create_table :recurring_invoice_schedules do |t|
      t.references :account, null: false, foreign_key: true
      t.references :source_invoice, null: false, foreign_key: { to_table: :invoices }
      t.string :name, null: false
      t.string :frequency, null: false, default: "monthly"
      t.integer :interval_count, null: false, default: 1
      t.integer :payment_terms_days, null: false, default: 14
      t.date :next_run_on, null: false
      t.date :ends_on
      t.string :status, null: false, default: "active"
      t.boolean :auto_send, null: false, default: false
      t.datetime :last_run_at

      t.timestamps
    end

    add_index :recurring_invoice_schedules, [:account_id, :status, :next_run_on], name: "index_recurring_schedules_on_account_status_next_run"

    add_reference :invoices, :recurring_invoice_schedule, foreign_key: true
    add_column :invoices, :generated_for_period, :date
    add_index :invoices, [:recurring_invoice_schedule_id, :generated_for_period], unique: true, name: "index_invoices_on_recurring_schedule_and_period"
  end
end