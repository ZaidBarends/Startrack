require "cgi"
require "digest"

module Billing
  module Gateways
    module Payfast
      class Signature < ApplicationService
        class << self
          def generate(payload:, passphrase: ENV["PAYFAST_PASSPHRASE"])
            data = normalized_payload(payload)
            query = data.map do |key, value|
              escaped = CGI.escape(value.to_s).gsub("+", "%20")
              "#{key}=#{escaped}"
            end.join("&")

            query = "#{query}&passphrase=#{CGI.escape(passphrase.to_s).gsub("+", "%20")}" if passphrase.present?
            Digest::MD5.hexdigest(query)
          end

          def valid_payload?(payload:, passphrase: ENV["PAYFAST_PASSPHRASE"])
            provided = payload["signature"].to_s
            return false if provided.blank?

            expected = generate(payload: payload.except("signature"), passphrase: passphrase)
            ActiveSupport::SecurityUtils.secure_compare(provided, expected)
          end

          private

          def normalized_payload(payload)
            payload.to_h
              .reject { |key, value| key.to_s == "signature" || value.nil? || value.to_s == "" }
              .transform_keys(&:to_s)
              .sort
          end
        end
      end
    end
  end
end