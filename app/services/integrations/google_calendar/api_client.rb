require "net/http"
require "uri"
require "json"
require "cgi"

module Integrations
  module GoogleCalendar
    class ApiClient
      class UnauthorizedError < StandardError; end

      API_BASE = "https://www.googleapis.com/calendar/v3".freeze

      def initialize(connection:)
        @connection = connection
      end

      def create_event(payload)
        response = request(
          method: :post,
          path: "/calendars/#{calendar_id}/events",
          body: payload
        )
        response.fetch("id")
      end

      def update_event(google_event_id:, payload:)
        request(
          method: :patch,
          path: "/calendars/#{calendar_id}/events/#{google_event_id}",
          body: payload
        )
      end

      def delete_event(google_event_id:)
        request(
          method: :delete,
          path: "/calendars/#{calendar_id}/events/#{google_event_id}"
        )
      end

      def list_events(time_min:, time_max:)
        request(
          method: :get,
          path: "/calendars/#{calendar_id}/events",
          params: {
            timeMin: time_min.iso8601,
            timeMax: time_max.iso8601,
            singleEvents: true,
            orderBy: "startTime"
          }
        ).fetch("items", [])
      end

      private

      attr_reader :connection

      def calendar_id
        CGI.escape(connection.calendar_id)
      end

      def request(method:, path:, params: {}, body: nil)
        uri = URI("#{API_BASE}#{path}")
        uri.query = URI.encode_www_form(params) if params.present?

        request = build_request(method, uri, body)
        request["Authorization"] = "Bearer #{connection.access_token}"

        response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) { |http| http.request(request) }
        return {} if response.code.to_i == 204

        parsed = response.body.present? ? JSON.parse(response.body) : {}

        raise UnauthorizedError, "Google API unauthorized" if response.code.to_i == 401
        raise StandardError, parsed.dig("error", "message").presence || "Google Calendar API request failed" unless response.code.to_i.between?(200, 299)

        parsed
      end

      def build_request(method, uri, body)
        request = case method
        when :get
          Net::HTTP::Get.new(uri)
        when :post
          Net::HTTP::Post.new(uri)
        when :patch
          Net::HTTP::Patch.new(uri)
        when :delete
          Net::HTTP::Delete.new(uri)
        else
          raise ArgumentError, "Unsupported method: #{method}"
        end

        return request if body.blank?

        request["Content-Type"] = "application/json"
        request.body = JSON.generate(body)
        request
      end
    end
  end
end