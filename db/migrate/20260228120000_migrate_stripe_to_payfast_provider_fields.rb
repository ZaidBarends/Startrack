class MigrateStripeToPayfastProviderFields < ActiveRecord::Migration[8.0]
  def up
    add_column :accounts, :payment_provider, :string
    add_column :accounts, :provider_customer_id, :string
    add_column :accounts, :provider_subscription_id, :string
    add_column :accounts, :provider_subscription_status, :string

    add_index :accounts, :provider_customer_id, unique: true
    add_index :accounts, :provider_subscription_id, unique: true

    add_column :invoices, :provider_checkout_id, :string
    add_column :invoices, :provider_payment_id, :string

    add_index :invoices, :provider_checkout_id, unique: true
    add_index :invoices, :provider_payment_id

    create_table :payment_webhook_receipts do |t|
      t.references :account, foreign_key: true
      t.string :provider, null: false
      t.string :provider_event_id, null: false
      t.string :event_type, null: false
      t.jsonb :payload, null: false, default: {}
      t.datetime :processed_at, null: false

      t.timestamps
    end

    add_index :payment_webhook_receipts, [:provider, :provider_event_id], unique: true, name: "index_payment_receipts_on_provider_and_event_id"

    execute <<~SQL
      UPDATE accounts
      SET
        payment_provider = 'stripe',
        provider_customer_id = stripe_customer_id,
        provider_subscription_id = stripe_subscription_id,
        provider_subscription_status = stripe_subscription_status
      WHERE stripe_customer_id IS NOT NULL OR stripe_subscription_id IS NOT NULL;
    SQL

    execute <<~SQL
      UPDATE invoices
      SET
        provider_checkout_id = stripe_checkout_session_id,
        provider_payment_id = stripe_payment_intent_id
      WHERE stripe_checkout_session_id IS NOT NULL OR stripe_payment_intent_id IS NOT NULL;
    SQL

    execute <<~SQL
      INSERT INTO payment_webhook_receipts (account_id, provider, provider_event_id, event_type, payload, processed_at, created_at, updated_at)
      SELECT
        account_id,
        'stripe',
        stripe_event_id,
        event_type,
        '{}'::jsonb,
        created_at,
        created_at,
        updated_at
      FROM stripe_webhook_events;
    SQL

    remove_index :accounts, :stripe_customer_id
    remove_index :accounts, :stripe_subscription_id
    remove_index :invoices, :stripe_checkout_session_id
    remove_index :invoices, :stripe_payment_intent_id

    remove_column :accounts, :stripe_customer_id
    remove_column :accounts, :stripe_subscription_id
    remove_column :accounts, :stripe_subscription_status
    remove_column :invoices, :stripe_checkout_session_id
    remove_column :invoices, :stripe_payment_intent_id

    drop_table :stripe_webhook_events
  end

  def down
    create_table :stripe_webhook_events do |t|
      t.string :stripe_event_id, null: false
      t.string :event_type, null: false
      t.references :account, foreign_key: true

      t.timestamps
    end

    add_index :stripe_webhook_events, :stripe_event_id, unique: true
    add_index :stripe_webhook_events, :event_type
    add_index :stripe_webhook_events, [:account_id, :created_at]

    add_column :accounts, :stripe_customer_id, :string
    add_column :accounts, :stripe_subscription_id, :string
    add_column :accounts, :stripe_subscription_status, :string
    add_index :accounts, :stripe_customer_id, unique: true
    add_index :accounts, :stripe_subscription_id, unique: true

    add_column :invoices, :stripe_checkout_session_id, :string
    add_column :invoices, :stripe_payment_intent_id, :string
    add_index :invoices, :stripe_checkout_session_id, unique: true
    add_index :invoices, :stripe_payment_intent_id

    execute <<~SQL
      UPDATE accounts
      SET
        stripe_customer_id = provider_customer_id,
        stripe_subscription_id = provider_subscription_id,
        stripe_subscription_status = provider_subscription_status
      WHERE payment_provider = 'stripe';
    SQL

    execute <<~SQL
      UPDATE invoices
      SET
        stripe_checkout_session_id = provider_checkout_id,
        stripe_payment_intent_id = provider_payment_id
      WHERE provider_checkout_id IS NOT NULL OR provider_payment_id IS NOT NULL;
    SQL

    execute <<~SQL
      INSERT INTO stripe_webhook_events (stripe_event_id, event_type, account_id, created_at, updated_at)
      SELECT
        provider_event_id,
        event_type,
        account_id,
        created_at,
        updated_at
      FROM payment_webhook_receipts
      WHERE provider = 'stripe';
    SQL

    drop_table :payment_webhook_receipts

    remove_index :accounts, :provider_customer_id
    remove_index :accounts, :provider_subscription_id
    remove_index :invoices, :provider_checkout_id
    remove_index :invoices, :provider_payment_id

    remove_column :accounts, :payment_provider
    remove_column :accounts, :provider_customer_id
    remove_column :accounts, :provider_subscription_id
    remove_column :accounts, :provider_subscription_status
    remove_column :invoices, :provider_checkout_id
    remove_column :invoices, :provider_payment_id
  end
end