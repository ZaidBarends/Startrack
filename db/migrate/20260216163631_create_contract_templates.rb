class CreateContractTemplates < ActiveRecord::Migration[8.0]
  def change
    create_table :contract_templates do |t|
      t.references :account, null: false, foreign_key: true
      t.string :name, null: false
      t.string :contract_type
      t.text :body, null: false
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :contract_templates, [:account_id, :contract_type]
  end
end
