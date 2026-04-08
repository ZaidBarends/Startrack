class CreateDailyKpiSnapshots < ActiveRecord::Migration[8.0]
  def change
    create_table :daily_kpi_snapshots do |t|
      t.references :account, null: false, foreign_key: true
      t.date :snapshot_on, null: false
      t.integer :revenue_cents, null: false, default: 0
      t.integer :outstanding_cents, null: false, default: 0
      t.integer :expenses_cents, null: false, default: 0
      t.integer :profit_cents, null: false, default: 0
      t.integer :overdue_invoices_count, null: false, default: 0
      t.integer :unsigned_contracts_count, null: false, default: 0

      t.timestamps
    end

    add_index :daily_kpi_snapshots, [:account_id, :snapshot_on], unique: true
  end
end