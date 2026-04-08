require "test_helper"

module Reporting
  class DailyKpiRollupTest < ActiveSupport::TestCase
    test "creates or updates daily snapshot for account" do
      account = accounts(:one)
      snapshot_on = Date.current + 1.day

      snapshot = Reporting::DailyKpiRollup.call(account: account, snapshot_on: snapshot_on)

      assert_not_nil snapshot
      assert_equal snapshot_on, snapshot.snapshot_on
      assert_equal account.id, snapshot.account_id
      assert_equal snapshot.revenue_amount - snapshot.expenses_amount, snapshot.profit_amount
    end
  end
end