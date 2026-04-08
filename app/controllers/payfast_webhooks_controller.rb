class PayfastWebhooksController < ActionController::Base
  protect_from_forgery with: :null_session

  def create
    return head(:service_unavailable) unless FeatureFlags.enabled?(:payfast_payments)

    payload = webhook_payload
    return head(:bad_request) unless identifiable_payload?(payload)
    return head(:bad_request) unless signature_valid?(payload)

    Billing::ProcessWebhookEvent.call(provider: "payfast", payload: normalized_payload(payload))

    head :ok
  rescue ActionController::ParameterMissing, ArgumentError
    head :bad_request
  end

  private

  def webhook_payload
    params.to_unsafe_h.except("controller", "action")
  end

  def signature_valid?(payload)
    return true if Rails.env.test?

    Billing::Gateways::Payfast::Signature.valid_payload?(payload: payload)
  end

  def normalized_payload(payload)
    event_type = payload["event_type"].presence

    if event_type.blank?
      event_type = if payload["subscription_id"].present? || payload["token"].present?
        "subscription.updated"
      elsif payload["payment_status"].to_s.casecmp("complete").zero?
        "checkout.completed"
      else
        "payment.updated"
      end
    end

    payload.merge(
      "provider_event_id" => payload["provider_event_id"].presence || payload["pf_payment_id"].presence || payload["m_payment_id"].presence,
      "event_type" => event_type
    )
  end

  def identifiable_payload?(payload)
    %w[provider_event_id pf_payment_id m_payment_id event_type payment_status subscription_id token].any? do |key|
      payload[key].present?
    end
  end
end
