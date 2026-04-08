class AddStripeFieldsForBilling < ActiveRecord::Migration[8.0]
  def change
    add_column :accounts, :stripe_customer_id, :string
    add_column :accounts, :stripe_subscription_id, :string
    add_column :accounts, :stripe_subscription_status, :string

    add_column :invoices, :stripe_checkout_session_id, :string
    add_column :invoices, :stripe_payment_intent_id, :string

    add_index :accounts, :stripe_customer_id, unique: true
    add_index :accounts, :stripe_subscription_id, unique: true
    add_index :invoices, :stripe_checkout_session_id, unique: true
    add_index :invoices, :stripe_payment_intent_id
  end
end