class CreateMemberships < ActiveRecord::Migration[8.0]
  def up
    create_table :memberships do |t|
      t.references :user, null: false, foreign_key: true
      t.references :account, null: false, foreign_key: true
      t.integer :role, null: false, default: 2
      t.integer :status, null: false, default: 0

      t.timestamps
    end

    add_index :memberships, [:user_id, :account_id], unique: true
    add_index :memberships, [:account_id, :role, :status]

    execute <<~SQL
      INSERT INTO memberships (user_id, account_id, role, status, created_at, updated_at)
      SELECT users.id, users.account_id, users.role, users.status, NOW(), NOW()
      FROM users
      ON CONFLICT (user_id, account_id) DO NOTHING
    SQL
  end

  def down
    drop_table :memberships
  end
end