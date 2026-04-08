class CreateAccounts < ActiveRecord::Migration[8.0]
  def change
    create_table :accounts do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.integer :plan, null: false, default: 0
      t.integer :status, null: false, default: 0

      t.timestamps
    end

    add_index :accounts, :slug, unique: true
  end
end
