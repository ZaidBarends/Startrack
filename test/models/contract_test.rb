require "test_helper"

class ContractTest < ActiveSupport::TestCase
  test "auto assigns share token on create" do
    contract = Contract.new(
      account: accounts(:one),
      client: clients(:one),
      project: projects(:one),
      title: "New Contract",
      status: "draft"
    )

    assert contract.valid?
    assert contract.share_token.present?
  end

  test "share token must be unique" do
    existing = contracts(:one)
    duplicate = Contract.new(
      account: existing.account,
      client: existing.client,
      project: existing.project,
      title: "Duplicate",
      share_token: existing.share_token
    )

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:share_token], "has already been taken"
  end

  test "template must belong to same account" do
    contract = Contract.new(
      account: accounts(:one),
      client: clients(:one),
      project: projects(:one),
      contract_template: contract_templates(:two),
      title: "Mismatched Template Contract"
    )

    assert_not contract.valid?
    assert_includes contract.errors[:contract_template], "must belong to the same account"
  end
end
