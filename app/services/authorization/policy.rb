module Authorization
  class Policy
    ROLE_ORDER = {
      "member" => 0,
      "admin" => 1,
      "owner" => 2
    }.freeze

    class << self
      def allows_role?(membership:, minimum_role:)
        return false if membership.blank? || membership.disabled?

        current_level = ROLE_ORDER[membership.role.to_s] || -1
        required_level = ROLE_ORDER[minimum_role.to_s] || 99

        current_level >= required_level
      end
    end
  end
end