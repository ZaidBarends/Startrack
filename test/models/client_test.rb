require "test_helper"

class ClientTest < ActiveSupport::TestCase
  test "requires name" do
    client = Client.new(account: accounts(:one), status: "active")

    assert_not client.valid?
    assert_includes client.errors[:name], "can't be blank"
  end

  test "status must be one of allowed statuses" do
    client = Client.new(account: accounts(:one), name: "Bad Status", status: "unknown")

    assert_not client.valid?
    assert_includes client.errors[:status], "is not included in the list"
  end
end
