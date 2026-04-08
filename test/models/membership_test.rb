require "test_helper"

class MembershipTest < ActiveSupport::TestCase
  test "requires unique user per account" do
    duplicate = Membership.new(
      user: users(:one),
      account: accounts(:one),
      role: :owner,
      status: :active
    )

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:user_id], "has already been taken"
  end

  test "allows same user in different accounts" do
    membership = Membership.new(
      user: users(:one),
      account: accounts(:two),
      role: :member,
      status: :active
    )

    assert membership.valid?
  end
end
