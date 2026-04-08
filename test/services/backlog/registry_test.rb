require "test_helper"

module Backlog
  class RegistryTest < ActiveSupport::TestCase
    test "loads configured backlog items" do
      items = Backlog::Registry.items

      assert items.any?
      assert items.any? { |item| item["id"] == "team_roles_permissions" }
    end
  end
end