class CreateClients < ActiveRecord::Migration[8.0]
  def change
    create_table :clients do |t|
      t.references :account, null: false, foreign_key: true
      t.string :name, null: false
      t.string :company_name
      t.string :email
      t.string :phone
      t.string :category
      t.string :status, null: false, default: "active"
      t.text :notes

      t.timestamps
    end

    add_index :clients, [:account_id, :status]
    add_index :clients, [:account_id, :email]
  end
end
