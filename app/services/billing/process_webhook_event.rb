module Billing
  class ProcessWebhookEvent < ApplicationService
    def initialize(provider:, payload:)
      @provider = provider
      @payload = payload
    end

    def call
      raise ArgumentError, "Missing provider" if provider.blank?
      raise ArgumentError, "Missing payload" if payload.blank?

      raise ArgumentError, "Missing provider event id" if provider_event_id.blank?
      raise ArgumentError, "Missing event type" if event_type.blank?

      account = resolve_account_for_event

      if PaymentWebhookReceipt.exists?(provider: provider, provider_event_id: provider_event_id)
        track_replay_drop!(account)
        return
      end

      PaymentWebhookReceipt.transaction do
        PaymentWebhookReceipt.create!(
          provider: provider,
          provider_event_id: provider_event_id,
          event_type: event_type,
          payload: payload,
          processed_at: Time.current,
          account: account
        )

        case event_type
        when "checkout.completed"
          process_checkout_completed
        when "subscription.updated", "subscription.deleted"
          process_subscription_update
        when "invoice.paid"
          process_invoice_paid
        end
      end
    rescue ActiveRecord::RecordNotUnique
      track_replay_drop!(resolve_account_for_event)
      nil
    end

    private

    attr_reader :provider, :payload

    def provider_event_id
      payload["provider_event_id"].presence || payload["pf_payment_id"].presence || generated_payload_fingerprint
    end

    def event_type
      payload["event_type"].presence || inferred_event_type
    end

    def inferred_event_type
      return "subscription.updated" if payload["subscription_id"].present? || payload["subscription_status"].present?
      return "checkout.completed" if payload["payment_status"].to_s.casecmp("complete").zero?

      "payment.updated"
    end

    def generated_payload_fingerprint
      Digest::SHA256.hexdigest(payload.to_h.sort_by { |key, _value| key.to_s }.to_h.to_json)
    end

    def process_checkout_completed
      invoice_id = payload["invoice_id"].presence || payload["custom_str2"].presence || payload["m_payment_id"].presence
      account_id = payload["account_id"].presence || payload["custom_str1"].presence
      return if invoice_id.blank?

      invoice_scope = Invoice.where(id: invoice_id)
      invoice_scope = invoice_scope.where(account_id: account_id) if account_id.present?
      invoice = invoice_scope.first
      return if invoice.blank?

      checkout_id = payload["provider_checkout_id"].presence || payload["custom_str3"].presence || payload["pf_payment_id"].presence || provider_event_id
      payment_id = payload["provider_payment_id"].presence || payload["pf_payment_id"].presence || provider_event_id

      return if invoice.payment_paid? && invoice.provider_checkout_id == checkout_id

      invoice.update!(
        provider_checkout_id: checkout_id,
        provider_payment_id: payment_id,
        payment_status: :paid,
        status: :paid,
        paid_at: Time.current
      )

      invoice.account.business_events.create!(
        event_type: "billing.checkout_completed",
        entity: invoice,
        metadata: {
          provider: provider,
          provider_checkout_id: checkout_id,
          provider_payment_id: payment_id
        },
        occurred_at: Time.current
      )
    end

    def process_subscription_update
      metadata_account_id = payload["account_id"].presence || payload["custom_str1"].presence
      account = if metadata_account_id.present?
        Account.find_by(id: metadata_account_id)
      elsif payload["provider_customer_id"].present?
        Account.find_by(provider_customer_id: payload["provider_customer_id"])
      end

      return if account.blank?

      account.update!(
        payment_provider: provider,
        provider_subscription_id: payload["subscription_id"].presence || payload["token"].presence || provider_event_id,
        provider_subscription_status: payload["subscription_status"].presence || payload["payment_status"].presence || "active"
      )

      account.business_events.create!(
        event_type: "billing.subscription_updated",
        metadata: {
          provider: provider,
          provider_subscription_id: account.provider_subscription_id,
          provider_subscription_status: account.provider_subscription_status,
          webhook_event_type: event_type
        },
        occurred_at: Time.current
      )
    end

    def process_invoice_paid
      metadata_account_id = payload["account_id"].presence || payload["custom_str1"].presence
      account = if metadata_account_id.present?
        Account.find_by(id: metadata_account_id)
      elsif payload["provider_customer_id"].present?
        Account.find_by(provider_customer_id: payload["provider_customer_id"])
      end

      return if account.blank?

      amount_paid = BigDecimal(payload["amount_gross"].presence || payload["amount_paid"].presence || "0")

      account.business_events.create!(
        event_type: "billing.invoice_paid",
        metadata: {
          provider: provider,
          provider_invoice_id: payload["invoice_id"].presence || payload["m_payment_id"].presence || provider_event_id,
          amount_paid: amount_paid.to_s("F")
        },
        occurred_at: Time.current
      )
    end

    def resolve_account_for_event
      case event_type
      when "checkout.completed"
        resolve_account_for_checkout_session
      when "subscription.updated", "subscription.deleted"
        resolve_account_for_subscription
      when "invoice.paid"
        resolve_account_for_invoice_paid
      end
    rescue StandardError
      nil
    end

    def resolve_account_for_checkout_session
      account_id = payload["account_id"].presence || payload["custom_str1"].presence
      return Account.find_by(id: account_id) if account_id.present?

      invoice_id = payload["invoice_id"].presence || payload["custom_str2"].presence || payload["m_payment_id"].presence
      return if invoice_id.blank?

      Invoice.find_by(id: invoice_id)&.account
    end

    def resolve_account_for_subscription
      account_id = payload["account_id"].presence || payload["custom_str1"].presence
      return Account.find_by(id: account_id) if account_id.present?

      customer_id = payload["provider_customer_id"].presence
      return if customer_id.blank?

      Account.find_by(provider_customer_id: customer_id)
    end

    def resolve_account_for_invoice_paid
      account_id = payload["account_id"].presence || payload["custom_str1"].presence
      return Account.find_by(id: account_id) if account_id.present?

      customer_id = payload["provider_customer_id"].presence
      return if customer_id.blank?

      Account.find_by(provider_customer_id: customer_id)
    end

    def track_replay_drop!(account)
      return if account.blank?

      account.business_events.create!(
        event_type: "billing.webhook_replay_dropped",
        metadata: {
          provider: provider,
          provider_event_id: provider_event_id,
          webhook_event_type: event_type
        },
        occurred_at: Time.current
      )
    end
  end
end