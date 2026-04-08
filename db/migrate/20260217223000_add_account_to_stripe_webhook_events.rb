class AddAccountToStripeWebhookEvents < ActiveRecord::Migration[8.0]
  def change
    add_reference :stripe_webhook_events, :account, foreign_key: true
    add_index :stripe_webhook_events, [:account_id, :created_at]
  end
end