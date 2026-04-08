raw_flags = Rails.application.config_for(:feature_flags)
Rails.configuration.x.feature_flags = raw_flags.deep_symbolize_keys