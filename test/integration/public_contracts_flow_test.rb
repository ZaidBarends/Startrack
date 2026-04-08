require "test_helper"

class PublicContractsFlowTest < ActionDispatch::IntegrationTest
  test "public view marks contract as viewed and logs event" do
    contract = Contract.create!(
      account: accounts(:one),
      client: clients(:one),
      project: projects(:one),
      title: "Public Review Contract",
      body: "Contract body",
      status: "sent",
      expires_at: Date.current + 14
    )

    request_and_verify_contract_otp(contract, "viewer@example.test")

    assert_difference("BusinessEvent.count", 1) do
      get public_contract_path(contract.share_token)
    end

    assert_response :success
    contract.reload
    assert_equal "viewed", contract.status
    assert_not_nil contract.viewed_at

    event = BusinessEvent.recent.first
    assert_equal "contract.viewed", event.event_type
    assert_equal contract.id, event.entity_id
  end

  test "public sign captures signer metadata and logs event" do
    contract = Contract.create!(
      account: accounts(:one),
      client: clients(:one),
      project: projects(:one),
      title: "Signature Contract",
      body: "Contract body",
      status: "sent",
      expires_at: Date.current + 14
    )

    request_and_verify_contract_otp(contract, "jordan@example.com")

    assert_difference("BusinessEvent.where(event_type: 'contract.signed').count", 1) do
      patch sign_public_contract_path(contract.share_token), params: {
        contract: {
          signer_name: "Jordan Client",
          signer_email: "jordan@example.com",
          signer_signature: "Jordan Client"
        }
      }
    end

    assert_redirected_to public_contract_path(contract.share_token)
    contract.reload
    assert_equal "signed", contract.status
    assert_not_nil contract.signed_at
    assert_equal "Jordan Client", contract.signer_name
    assert_equal "jordan@example.com", contract.signer_email
    assert_equal "Jordan Client", contract.signer_signature
    assert_not_nil contract.signed_ip
    assert_not_nil contract.signed_user_agent

    event_types = BusinessEvent.recent.limit(2).pluck(:event_type)
    assert_includes event_types, "contract.viewed"
    assert_includes event_types, "contract.signed"
  end

  test "public sign requires all signature fields" do
    contract = Contract.create!(
      account: accounts(:one),
      client: clients(:one),
      project: projects(:one),
      title: "Incomplete Signature Contract",
      body: "Contract body",
      status: "sent",
      expires_at: Date.current + 14
    )

    request_and_verify_contract_otp(contract, "required@example.test")

    assert_no_difference("BusinessEvent.where(event_type: 'contract.signed').count") do
      patch sign_public_contract_path(contract.share_token), params: {
        contract: {
          signer_name: "",
          signer_email: "",
          signer_signature: ""
        }
      }
    end

    assert_response :unprocessable_entity
    contract.reload
    assert_not_equal "signed", contract.status
  end

  test "public contract flow is unavailable when feature is disabled" do
    contract = contracts(:one)
    ENV["FEATURE_PUBLIC_SIGNING"] = "false"

    get public_contract_path(contract.share_token)

    assert_response :service_unavailable
    assert_includes response.body, "currently unavailable"
  ensure
    ENV.delete("FEATURE_PUBLIC_SIGNING")
  end

  private

  def request_and_verify_contract_otp(contract, email)
    post request_otp_public_contract_path(contract.share_token), params: { recipient_email: email }
    assert_redirected_to public_contract_path(contract.share_token)

    code = response.headers["X-Debug-Otp"]
    assert code.present?

    patch verify_otp_public_contract_path(contract.share_token), params: {
      recipient_email: email,
      otp_code: code
    }
    assert_redirected_to public_contract_path(contract.share_token)
  end
end