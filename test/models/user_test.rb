require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "requires name and email" do
    user = User.new(account: accounts(:one), password: "Password12345!", password_confirmation: "Password12345!")

    assert_not user.valid?
    assert_includes user.errors[:name], "can't be blank"
    assert_includes user.errors[:email], "can't be blank"
  end

  test "email must be unique within account" do
    existing = users(:one)
    duplicate = User.new(
      account: existing.account,
      name: "Another",
      email: existing.email,
      password: "Password12345!",
      password_confirmation: "Password12345!"
    )

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:email], "has already been taken"
  end

  test "email can be reused in different account" do
    existing = users(:one)
    user = User.new(
      account: accounts(:two),
      name: "Cross Account",
      email: existing.email,
      password: "Password12345!",
      password_confirmation: "Password12345!"
    )

    assert user.valid?
  end

  test "requires minimum password length on create" do
    user = User.new(
      account: accounts(:one),
      name: "Short Password",
      email: "short@example.test",
      password: "short",
      password_confirmation: "short"
    )

    assert_not user.valid?
    assert_includes user.errors[:password], "is too short (minimum is 8 characters)"
  end
end
