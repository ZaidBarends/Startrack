module Billing
  class CreateInvoiceCheckoutSession < Billing::BaseService
    def initialize(account:, invoice:, success_url:, cancel_url:, notify_url:)
      super(account: account)
      @invoice = invoice
      @success_url = success_url
      @cancel_url = cancel_url
      @notify_url = notify_url
    end

    def call
      ensure_provider_customer_reference!

      Billing::Gateways::Payfast::Client.call(
        account: account,
        invoice: invoice,
        success_url: success_url,
        cancel_url: cancel_url,
        notify_url: notify_url
      )
    end

    private

    attr_reader :invoice, :success_url, :cancel_url, :notify_url

    def ensure_provider_customer_reference!
      return if account.provider_customer_id.present?

      account.update!(
        payment_provider: "payfast",
        provider_customer_id: "pf_cus_#{account.id}"
      )
    end
  end
end