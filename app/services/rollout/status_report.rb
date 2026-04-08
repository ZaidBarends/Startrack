module Rollout
  class StatusReport < ApplicationService
    def initialize(stage: nil)
      @stage = (stage.presence || ENV["ROLLOUT_STAGE"].presence || default_stage).to_s
    end

    def call
      {
        stage: stage,
        description: current_stage_config[:description],
        expected_flags: expected_flags,
        actual_flags: actual_flags,
        mismatches: mismatches
      }
    end

    private

    attr_reader :stage

    def rollout_config
      Rails.configuration.x.rollout || {}
    end

    def stages_config
      rollout_config.fetch(:stages, {})
    end

    def default_stage
      rollout_config.fetch(:stage, :internal)
    end

    def current_stage_config
      stages_config.fetch(stage.to_sym, stages_config.fetch(default_stage.to_sym, {}))
    end

    def expected_flags
      current_stage_config.fetch(:expected_flags, {})
    end

    def actual_flags
      expected_flags.keys.index_with { |key| FeatureFlags.enabled?(key) }
    end

    def mismatches
      expected_flags.each_with_object({}) do |(key, expected), diff|
        actual = actual_flags[key]
        diff[key] = { expected: expected, actual: actual } unless actual == expected
      end
    end
  end
end