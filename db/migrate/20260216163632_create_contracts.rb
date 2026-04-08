class CreateContracts < ActiveRecord::Migration[8.0]
  def change
    create_table :contracts do |t|
      t.references :account, null: false, foreign_key: true
      t.references :client, null: false, foreign_key: true
      t.references :project
      t.references :contract_template, foreign_key: true
      t.string :title, null: false
      t.text :body
      t.string :status, null: false, default: "draft"
      t.datetime :sent_at
      t.datetime :signed_at
      t.date :expires_at
      t.string :share_token, null: false

      t.timestamps
    end

    add_index :contracts, :share_token, unique: true
    add_index :contracts, [:account_id, :status]
  end
end
