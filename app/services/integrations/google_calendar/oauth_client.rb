require "net/http"
require "uri"
require "json"

module Integrations
  module GoogleCalendar
    class OauthClient
      AUTH_BASE_URL = "https://accounts.google.com/o/oauth2/v2/auth".freeze
      TOKEN_URL = "https://oauth2.googleapis.com/token".freeze

      def authorization_url(state:)
        uri = URI(AUTH_BASE_URL)
        uri.query = URI.encode_www_form(
          client_id: client_id,
          redirect_uri: redirect_uri,
          response_type: "code",
          scope: "https://www.googleapis.com/auth/calendar",
          access_type: "offline",
          prompt: "consent",
          include_granted_scopes: "true",
          state: state
        )
        uri.to_s
      end

      def exchange_code(code:)
        token_request(
          code: code,
          grant_type: "authorization_code"
        )
      end

      def refresh(refresh_token:)
        token_request(
          refresh_token: refresh_token,
          grant_type: "refresh_token"
        )
      end

      private

      def token_request(payload)
        uri = URI(TOKEN_URL)
        request = Net::HTTP::Post.new(uri)
        request.set_form_data(
          payload.merge(
            client_id: client_id,
            client_secret: client_secret,
            redirect_uri: redirect_uri
          )
        )

        response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) { |http| http.request(request) }
        parsed = JSON.parse(response.body)
        return parsed if response.code.to_i.between?(200, 299)

        raise StandardError, parsed["error_description"].presence || parsed["error"].presence || "Google OAuth request failed"
      end

      def client_id
        ENV.fetch("GOOGLE_OAUTH_CLIENT_ID")
      end

      def client_secret
        ENV.fetch("GOOGLE_OAUTH_CLIENT_SECRET")
      end

      def redirect_uri
        ENV.fetch("GOOGLE_OAUTH_REDIRECT_URI")
      end
    end
  end
end