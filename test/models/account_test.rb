require "test_helper"

class AccountTest < ActiveSupport::TestCase
  test "requires name and slug" do
    account = Account.new

    assert_not account.valid?
    assert_includes account.errors[:name], "can't be blank"
    assert_includes account.errors[:slug], "can't be blank"
  end

  test "slug must be unique" do
    existing = accounts(:one)
    duplicate = Account.new(name: "Duplicate", slug: existing.slug)

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:slug], "has already been taken"
  end
end
