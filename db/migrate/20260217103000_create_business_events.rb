class CreateBusinessEvents < ActiveRecord::Migration[8.0]
  def change
    create_table :business_events do |t|
      t.references :account, null: false, foreign_key: true
      t.string :event_type, null: false
      t.references :entity, polymorphic: true
      t.jsonb :metadata, null: false, default: {}
      t.datetime :occurred_at, null: false

      t.timestamps
    end

    add_index :business_events, [:account_id, :event_type, :occurred_at]
    add_index :business_events, :occurred_at
  end
end