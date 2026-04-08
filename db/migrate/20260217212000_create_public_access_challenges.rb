class CreatePublicAccessChallenges < ActiveRecord::Migration[8.0]
  def change
    create_table :public_access_challenges do |t|
      t.references :account, null: false, foreign_key: true
      t.references :challengeable, polymorphic: true, null: false
      t.string :recipient_email, null: false
      t.string :code_digest, null: false
      t.integer :attempts_count, null: false, default: 0
      t.datetime :last_sent_at, null: false
      t.datetime :expires_at, null: false
      t.datetime :consumed_at

      t.timestamps
    end

    add_index :public_access_challenges, [:challengeable_type, :challengeable_id, :recipient_email], name: "idx_public_access_challenge_lookup"
    add_index :public_access_challenges, :expires_at
  end
end
