class CreateExpenses < ActiveRecord::Migration[8.0]
  def change
    create_table :expenses do |t|
      t.references :account, null: false, foreign_key: true
      t.references :project
      t.string :vendor
      t.string :description, null: false
      t.string :category, null: false, default: "other"
      t.integer :amount_cents, null: false, default: 0
      t.date :incurred_on
      t.boolean :tax_deductible, null: false, default: false

      t.timestamps
    end

    add_index :expenses, [:account_id, :category]
  end
end
