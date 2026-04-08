module Contracts
  class TemplateRenderer < ApplicationService
    PLACEHOLDERS = {
      "account.name" => ->(contract) { contract.account&.name },
      "client.name" => ->(contract) { contract.client&.name },
      "client.company_name" => ->(contract) { contract.client&.company_name },
      "client.email" => ->(contract) { contract.client&.email },
      "project.title" => ->(contract) { contract.project&.title },
      "contract.title" => ->(contract) { contract.title },
      "contract.expires_at" => ->(contract) { contract.expires_at&.to_s },
      "contract.sent_at" => ->(contract) { contract.sent_at&.to_s }
    }.freeze

    def self.placeholder_keys
      PLACEHOLDERS.keys
    end

    def initialize(contract:, content:)
      @contract = contract
      @content = content.to_s
    end

    def call
      content.gsub(/\{\{\s*([a-zA-Z0-9_.]+)\s*\}\}/) do |_match|
        placeholder_value(Regexp.last_match(1))
      end
    end

    private

    attr_reader :contract, :content

    def placeholder_value(key)
      resolver = PLACEHOLDERS[key]
      return "{{#{key}}}" if resolver.blank?

      resolver.call(contract).presence || ""
    end
  end
end