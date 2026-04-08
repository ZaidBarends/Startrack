require "test_helper"

module Reporting
  class SecurityPostReleaseSummaryTest < ActiveSupport::TestCase
    test "returns security-specific metrics" do
      account = accounts(:one)
      account.business_events.create!(event_type: "security.authorization.denied", occurred_at: Time.current, metadata: {})
      account.business_events.create!(event_type: "public_access.otp_failed", occurred_at: Time.current, metadata: {})
      PaymentWebhookReceipt.create!(
        provider: "payfast",
        provider_event_id: "evt_security_summary_1",
        event_type: "invoice.paid",
        account: account,
        payload: {},
        processed_at: Time.current
      )

      summary = SecurityPostReleaseSummary.call(account: account, from: 7.days.ago.to_date, to: Date.current)

      assert_equal :single_account, summary[:account_scope]
      assert_operator summary[:events][:authorization_denied], :>=, 1
      assert_operator summary[:events][:otp_failed], :>=, 1
      assert_operator summary[:webhooks][:processed], :>=, 1
      assert summary[:otp].key?(:expired_unconsumed)
    end
  end
end