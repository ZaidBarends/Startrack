require "test_helper"

module Reporting
  class PostReleaseSummaryTest < ActiveSupport::TestCase
    test "returns aggregated event and lifecycle metrics" do
      summary = Reporting::PostReleaseSummary.call(account: accounts(:one), from: 30.days.ago.to_date, to: Date.current)

      assert_equal :single_account, summary[:account_scope]
      assert summary[:events].key?(:invoice_sent)
      assert summary[:invoices].key?(:created)
      assert summary[:contracts].key?(:signed)
      assert summary[:usage_warnings].key?(:soft_limit_overages)
    end
  end
end