module Reporting
  class BaseService < ApplicationService
    attr_reader :account

    def initialize(account:)
      @account = account
    end
  end
end