require "test_helper"

class ContractsFlowTest < ActionDispatch::IntegrationTest
  test "lists contracts" do
    get contracts_path

    assert_response :success
    assert_includes response.body, contracts(:one).title
  end

  test "creates contract and copies template body when empty" do
    template = ContractTemplate.create!(
      account: accounts(:one),
      name: "Service Template",
      contract_type: "service",
      body: "This agreement is between {{client.name}} and {{account.name}}.",
      active: true
    )

    assert_difference("Contract.count", 1) do
      post contracts_path, params: {
        contract: {
          client_id: clients(:one).id,
          project_id: projects(:one).id,
          contract_template_id: template.id,
          title: "Template Derived Contract",
          body: "",
          status: "draft",
          expires_at: Date.current + 14
        }
      }
    end

    contract = Contract.order(:id).last
    assert_redirected_to contract_path(contract)
    assert_equal "This agreement is between #{clients(:one).name} and #{accounts(:one).name}.", contract.body
  end

  test "updates and deletes contract" do
    contract = contracts(:one)

    patch contract_path(contract), params: {
      contract: {
        status: "signed",
        title: "Signed Contract",
        signer_name: "Admin Signed",
        signer_email: "admin@example.com",
        signer_signature: "Admin Signed"
      }
    }
    assert_redirected_to contract_path(contract)
    contract.reload
    assert_equal "signed", contract.status
    assert_equal "Signed Contract", contract.title

    assert_difference("Contract.count", -1) do
      delete contract_path(contract)
    end
    assert_redirected_to contracts_path
  end
end
