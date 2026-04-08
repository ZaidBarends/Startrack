require "test_helper"

module Limits
  class PolicyTest < ActiveSupport::TestCase
    test "returns free plan limits" do
      policy = Limits::Policy.new(account: accounts(:one))

      assert_equal 3, policy.limits[:clients_total]
      assert_equal 5, policy.limits[:projects_total]
      assert_equal 5, policy.limits[:invoices_monthly]
      assert_equal 3, policy.limits[:contracts_monthly]
    end

    test "detects overages for free plan" do
      account = accounts(:one)

      3.times do |index|
        account.clients.create!(name: "Extra Client #{index}", status: "active")
      end

      policy = Limits::Policy.new(account: account)
      overages = policy.overages

      assert overages.any? { |entry| entry[:key] == :clients_total }
    end
  end
end