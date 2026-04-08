module Backlog
  class Registry
    def self.items
      data.fetch("items", [])
    end

    def self.data
      @data ||= YAML.load_file(Rails.root.join("config/backlog.yml"))
    end
    private_class_method :data
  end
end