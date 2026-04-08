module Integrations
  module GoogleCalendar
    class TokenRefresher < ApplicationService
      def initialize(connection:)
        @connection = connection
      end

      def call
        return connection if connection.refresh_token.blank?

        tokens = OauthClient.new.refresh(refresh_token: connection.refresh_token)
        connection.update!(
          access_token: tokens.fetch("access_token"),
          refresh_token: tokens["refresh_token"].presence || connection.refresh_token,
          expires_at: Time.current + tokens.fetch("expires_in").to_i.seconds,
          last_refreshed_at: Time.current,
          sync_enabled: true,
          last_sync_error: nil
        )
        connection
      rescue StandardError => error
        connection.disable_sync!(error.message)
        connection
      end

      private

      attr_reader :connection
    end
  end
end