raw_rollout = Rails.application.config_for(:rollout)
Rails.configuration.x.rollout = raw_rollout.deep_symbolize_keys