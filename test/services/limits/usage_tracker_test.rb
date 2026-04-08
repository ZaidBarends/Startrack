require "test_helper"

module Limits
  class UsageTrackerTest < ActiveSupport::TestCase
    test "creates or updates current month snapshot" do
      account = accounts(:one)

      result = Limits::UsageTracker.call(account: account, resource_key: :clients_total)

      assert_not_nil result
      snapshot = account.usage_snapshots.find_by(period_start: Date.current.beginning_of_month)
      assert_not_nil snapshot
      assert_equal account.clients.count, snapshot.metrics["clients_total"]
    end

    test "emits overage business event when limit exceeded" do
      account = accounts(:one)

      3.times do |index|
        account.clients.create!(name: "Limit Client #{index}", status: "active")
      end

      assert_difference("BusinessEvent.where(event_type: 'limits.overage_detected').count", 1) do
        result = Limits::UsageTracker.call(account: account, resource_key: :clients_total)
        assert_equal true, result[:over_limit]
      end
    end
  end
end