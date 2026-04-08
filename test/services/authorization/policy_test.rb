require "test_helper"

module Authorization
  class PolicyTest < ActiveSupport::TestCase
    test "allows owner for owner minimum" do
      membership = memberships(:one_owner)

      assert Policy.allows_role?(membership: membership, minimum_role: :owner)
    end

    test "allows admin for admin minimum" do
      membership = Membership.new(role: :admin, status: :active)

      assert Policy.allows_role?(membership: membership, minimum_role: :admin)
    end

    test "denies admin for owner minimum" do
      membership = Membership.new(role: :admin, status: :active)

      assert_not Policy.allows_role?(membership: membership, minimum_role: :owner)
    end

    test "denies disabled membership" do
      membership = Membership.new(role: :owner, status: :disabled)

      assert_not Policy.allows_role?(membership: membership, minimum_role: :admin)
    end
  end
end
