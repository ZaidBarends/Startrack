require "test_helper"

class ClientsFlowTest < ActionDispatch::IntegrationTest
  test "lists clients" do
    get clients_path

    assert_response :success
    assert_includes response.body, clients(:one).name
  end

  test "creates updates and deletes client" do
    assert_difference("Client.count", 1) do
      post clients_path, params: {
        client: {
          name: "New Client",
          company_name: "New Co",
          email: "newclient@example.test",
          phone: "+1-555-0200",
          category: "one-off",
          status: "active",
          notes: "Created in test"
        }
      }
    end

    created = Client.order(:id).last
    assert_redirected_to client_path(created)

    patch client_path(created), params: {
      client: { name: "Renamed Client", status: "inactive" }
    }
    assert_redirected_to client_path(created)
    assert_equal "Renamed Client", created.reload.name

    assert_difference("Client.count", -1) do
      delete client_path(created)
    end

    assert_redirected_to clients_path
  end
  
    test "shows soft limit warning when free client limit is exceeded" do
      account = accounts(:one)

      3.times do |index|
        account.clients.create!(name: "Limit Seed #{index}", status: "active")
      end

      post clients_path, params: {
        client: {
          name: "Over Limit Client",
          company_name: "Over Co",
          email: "over-limit@example.test",
          status: "active"
        }
      }

      follow_redirect!
      assert_response :success
      assert_includes response.body, "Soft limit reached"
    end
end
