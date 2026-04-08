class AddDeliveryFieldsToInvoices < ActiveRecord::Migration[8.0]
  def change
    add_column :invoices, :sent_at, :datetime
    add_column :invoices, :viewed_at, :datetime
    add_column :invoices, :public_token, :string
    add_column :invoices, :last_sent_to, :string

    add_index :invoices, :public_token, unique: true
    add_index :invoices, :sent_at
    add_index :invoices, :viewed_at
  end
end