require "test_helper"

module Security
  class IntegrityCheckTest < ActiveSupport::TestCase
    test "returns zeroed checks for healthy fixture state" do
      result = IntegrityCheck.call(account: accounts(:one))

      assert_equal :single_account, result[:account_scope]
      assert_equal 0, result[:checks][:active_accounts_without_active_owner]
      assert_equal 0, result[:checks][:active_memberships_for_disabled_users]
      assert result[:details].key?(:active_accounts_without_active_owner)
      assert result[:ok]
    end

    test "detects active account without active owner" do
      account = Account.create!(name: "No Owner", slug: "no-owner", plan: :free, status: :active)
      user = User.create!(
        account: account,
        name: "Disabled Owner",
        email: "disabled-owner@example.test",
        role: :owner,
        status: :disabled,
        password: "Password12345!",
        password_confirmation: "Password12345!"
      )
      Membership.find_by!(user: user, account: account).update!(status: :disabled)

      result = IntegrityCheck.call(account: account)

      assert_equal 1, result[:checks][:active_accounts_without_active_owner]
      assert_not result[:ok]
    end
  end
end