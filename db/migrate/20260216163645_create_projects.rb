class CreateProjects < ActiveRecord::Migration[8.0]
  def change
    create_table :projects do |t|
      t.references :account, null: false, foreign_key: true
      t.references :client, null: false, foreign_key: true
      t.string :title, null: false
      t.string :status, null: false, default: "active"
      t.date :starts_on
      t.date :ends_on
      t.decimal :hourly_rate, precision: 10, scale: 2, null: false, default: 0
      t.integer :budget_cents, null: false, default: 0
      t.text :description

      t.timestamps
    end

    add_index :projects, [:account_id, :status]
  end
end
