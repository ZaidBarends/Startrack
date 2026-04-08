require "test_helper"

class HomeAuthFlowTest < ActionDispatch::IntegrationTest
  test "public home renders get started and sign in" do
    get root_path

    assert_response :success
    assert_includes response.body, "Startrack"
    assert_includes response.body, "Get Started"
    assert_includes response.body, "Sign In"
  end

  test "user can sign in and sign out" do
    post sign_in_path, params: {
      email: users(:one).email,
      password: "Password12345!"
    }

    assert_redirected_to dashboard_path

    delete sign_out_path
    assert_redirected_to root_path
  end

  test "user can sign up" do
    assert_difference("User.count", 1) do
      post sign_up_path, params: {
        account_name: "New Account",
        user: {
          name: "New Owner",
          email: "new-owner@example.test",
          password: "password123",
          password_confirmation: "password123"
        }
      }
    end

    assert_redirected_to dashboard_path
  end
end