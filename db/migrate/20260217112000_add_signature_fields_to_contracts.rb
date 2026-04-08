class AddSignatureFieldsToContracts < ActiveRecord::Migration[8.0]
  def change
    add_column :contracts, :viewed_at, :datetime
    add_column :contracts, :declined_at, :datetime
    add_column :contracts, :signer_name, :string
    add_column :contracts, :signer_email, :string
    add_column :contracts, :signer_signature, :string
    add_column :contracts, :signed_ip, :string
    add_column :contracts, :signed_user_agent, :string

    add_index :contracts, :viewed_at
    add_index :contracts, :declined_at
    add_index :contracts, :signer_email
  end
end