require "test_helper"
require "uri"
require "cgi"

class GoogleCalendarConnectionsFlowTest < ActionDispatch::IntegrationTest
  setup do
    ensure_encryption_keys!
  end

  test "create redirects to Google OAuth URL" do
    sign_in_user!(user: users(:two))

    with_oauth_client_method(:authorization_url, proc { |state:| "https://accounts.google.com/o/oauth2/v2/auth?state=#{state}" }) do
      post google_calendar_connection_path
    end

    assert_response :redirect
    assert_includes response.location, "https://accounts.google.com/o/oauth2/v2/auth"
  end

  test "callback rejects invalid state" do
    sign_in_user!(user: users(:two))

    get callback_google_calendar_connection_path, params: {
      code: "oauth-code",
      state: "wrong-state"
    }

    assert_redirected_to calendar_path
    follow_redirect!
    assert_includes response.body, "Google OAuth state validation failed"
  end

  test "callback stores tokens when state is valid" do
    sign_in_user!(user: users(:two))

    with_oauth_client_method(:authorization_url, proc { |state:| "https://accounts.google.com/o/oauth2/v2/auth?state=#{state}" }) do
      post google_calendar_connection_path
    end

    state = extract_query_value(response.location, "state")
    assert state.present?

    token_payload = {
      "access_token" => "new-access-token",
      "refresh_token" => "new-refresh-token",
      "expires_in" => 3600
    }

    with_oauth_client_method(:exchange_code, proc { |code:| token_payload }) do
      get callback_google_calendar_connection_path, params: {
        code: "valid-oauth-code",
        state: state
      }
    end

    assert_redirected_to calendar_path

    connection = accounts(:two).reload.google_calendar_connection
    assert_not_nil connection
    assert_equal "new-access-token", connection.access_token
    assert_equal "new-refresh-token", connection.refresh_token
    assert_equal true, connection.sync_enabled
    assert_not_nil connection.expires_at
  end

  private

  def ensure_encryption_keys!
    encryption_config = Rails.application.config.active_record.encryption

    encryption_config.primary_key ||= SecureRandom.hex(32)
    encryption_config.deterministic_key ||= SecureRandom.hex(32)
    encryption_config.key_derivation_salt ||= SecureRandom.hex(32)

    ActiveRecord::Encryption.configure(
      primary_key: encryption_config.primary_key,
      deterministic_key: encryption_config.deterministic_key,
      key_derivation_salt: encryption_config.key_derivation_salt
    )
  end

  def sign_in_user!(user: users(:one))
    post sign_in_path, params: {
      email: user.email,
      password: "Password12345!"
    }

    assert_redirected_to dashboard_path
  end

  def with_oauth_client_method(method_name, implementation)
    klass = Integrations::GoogleCalendar::OauthClient
    original_method = klass.instance_method(method_name)

    klass.define_method(method_name) do |**kwargs|
      implementation.call(**kwargs)
    end

    yield
  ensure
    klass.define_method(method_name, original_method)
  end

  def extract_query_value(url, key)
    uri = URI.parse(url)
    params = CGI.parse(uri.query.to_s)
    params[key]&.first
  end
end