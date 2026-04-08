module Tasks
  class ApplyTemplates < ApplicationService
    def initialize(account:, client:, template_ids:, start_on: nil)
      @account = account
      @client = client
      @template_ids = Array(template_ids).map(&:to_i).uniq
      @start_on = start_on
    end

    def call
      return [] if template_ids.empty?

      templates = account.tasks.templates.where(id: template_ids)
      created_tasks = []

      Task.transaction do
        templates.find_each do |template|
          task = account.tasks.create!(
            client: client,
            project: template.project,
            title: template.title,
            description: template.description,
            status: "todo",
            priority: template.priority,
            due_date: resolved_due_date(template),
            estimated_duration_minutes: template.estimated_duration_minutes,
            is_template: false,
            template_category: template.template_category,
            scheduled_start_at: template.scheduled_start_at,
            scheduled_end_at: template.scheduled_end_at
          )

          Tasks::SyncCalendarEvent.call(task: task)
          created_tasks << task
        end
      end

      created_tasks
    end

    private

    attr_reader :account, :client, :template_ids, :start_on

    def resolved_due_date(template)
      return start_on if start_on.present?

      template.due_date
    end
  end
end