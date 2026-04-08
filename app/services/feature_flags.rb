class FeatureFlags
  class << self
    def enabled?(key)
      env_override = ENV[env_key(key)]
      return cast_boolean(env_override) unless env_override.nil?

      config_flags.fetch(key.to_sym, false)
    end

    private

    def config_flags
      Rails.configuration.x.feature_flags || {}
    end

    def env_key(key)
      "FEATURE_#{key.to_s.upcase}"
    end

    def cast_boolean(value)
      ActiveModel::Type::Boolean.new.cast(value)
    end
  end
end