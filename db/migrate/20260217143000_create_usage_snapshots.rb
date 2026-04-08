class CreateUsageSnapshots < ActiveRecord::Migration[8.0]
  def change
    create_table :usage_snapshots do |t|
      t.references :account, null: false, foreign_key: true
      t.date :period_start, null: false
      t.jsonb :metrics, null: false, default: {}

      t.timestamps
    end

    add_index :usage_snapshots, [:account_id, :period_start], unique: true
  end
end