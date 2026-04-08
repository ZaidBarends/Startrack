require "test_helper"

module Integrations
  module GoogleCalendar
    class TokenRefresherTest < ActiveSupport::TestCase
      setup do
        ensure_encryption_keys!
      end

      test "refresh updates tokens and keeps sync enabled" do
        connection = GoogleCalendarConnection.create!(
          account: accounts(:two),
          user: users(:two),
          access_token: "old-access",
          refresh_token: "old-refresh",
          expires_at: 10.minutes.ago,
          sync_enabled: true
        )

        original_refresh = OauthClient.instance_method(:refresh)
        OauthClient.define_method(:refresh) do |refresh_token:|
          {
            "access_token" => "new-access",
            "refresh_token" => "new-refresh",
            "expires_in" => 1800
          }
        end

        begin
          result = TokenRefresher.call(connection: connection)
        ensure
          OauthClient.define_method(:refresh, original_refresh)
        end

        result.reload
        assert_equal "new-access", result.access_token
        assert_equal "new-refresh", result.refresh_token
        assert_equal true, result.sync_enabled
        assert_nil result.last_sync_error
        assert result.expires_at > Time.current
      end

      test "refresh failure disables sync and records error" do
        connection = GoogleCalendarConnection.create!(
          account: accounts(:two),
          user: users(:two),
          access_token: "old-access",
          refresh_token: "old-refresh",
          expires_at: 10.minutes.ago,
          sync_enabled: true
        )

        original_refresh = OauthClient.instance_method(:refresh)
        OauthClient.define_method(:refresh) do |refresh_token:|
          raise StandardError, "invalid_grant"
        end

        begin
          result = TokenRefresher.call(connection: connection)
        ensure
          OauthClient.define_method(:refresh, original_refresh)
        end

        result.reload
        assert_equal false, result.sync_enabled
        assert_equal "invalid_grant", result.last_sync_error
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
    end
  end
end