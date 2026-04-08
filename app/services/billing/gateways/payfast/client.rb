require "uri"
require "securerandom"

module Billing
  module Gateways
    module Payfast
      class Client < Billing::BaseService
        CheckoutSession = Struct.new(:id, :url, keyword_init: true)

        def initialize(account:, invoice:, success_url:, cancel_url:, notify_url:)
          super(account: account)
          @invoice = invoice
          @success_url = success_url
          @cancel_url = cancel_url
          @notify_url = notify_url
        end

        def call
          request_id = "pf_chk_#{SecureRandom.hex(8)}"
          params = checkout_params(request_id: request_id)
          signature = Billing::Gateways::Payfast::Signature.generate(payload: params)
          query = URI.encode_www_form(params.merge(signature: signature))

          CheckoutSession.new(
            id: request_id,
            url: "#{base_url}/eng/process?#{query}"
          )
        end

        private

        attr_reader :invoice, :success_url, :cancel_url, :notify_url

        def checkout_params(request_id:)
          {
            merchant_id: ENV.fetch("PAYFAST_MERCHANT_ID"),
            merchant_key: ENV.fetch("PAYFAST_MERCHANT_KEY"),
            return_url: success_url,
            cancel_url: cancel_url,
            notify_url: notify_url,
            name_first: account.name.to_s,
            email_address: invoice.client&.email.presence || fallback_email,
            m_payment_id: invoice.id.to_s,
            amount: format("%.2f", invoice.total_amount.to_d),
            item_name: "Invoice #{invoice.number}",
            custom_str1: account.id.to_s,
            custom_str2: invoice.id.to_s,
            custom_str3: request_id
          }
        end

        def fallback_email
          "billing+#{account.slug}@example.test"
        end

        def base_url
          ENV.fetch("PAYFAST_BASE_URL", "https://sandbox.payfast.co.za")
        end
      end
    end
  end
end