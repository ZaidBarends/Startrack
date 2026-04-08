class CreateInvoices < ActiveRecord::Migration[8.0]
  def change
    create_table :invoices do |t|
      t.references :account, null: false, foreign_key: true
      t.references :client, null: false, foreign_key: true
      t.references :project
      t.string :number, null: false
      t.date :issue_date
      t.date :due_date
      t.string :status, null: false, default: "draft"
      t.string :currency, null: false, default: "USD"
      t.integer :subtotal_cents, null: false, default: 0
      t.integer :tax_cents, null: false, default: 0
      t.integer :discount_cents, null: false, default: 0
      t.integer :total_cents, null: false, default: 0
      t.string :payment_status, null: false, default: "unpaid"
      t.datetime :paid_at

      t.timestamps
    end

    add_index :invoices, [:account_id, :number], unique: true
    add_index :invoices, [:account_id, :status]
  end
end
