require "test_helper"

class ContractTemplateTest < ActiveSupport::TestCase
  test "requires name and body" do
    template = ContractTemplate.new(account: accounts(:one))

    assert_not template.valid?
    assert_includes template.errors[:name], "can't be blank"
    assert_includes template.errors[:body], "can't be blank"
  end
end
