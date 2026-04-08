require "test_helper"

module Tasks
  class ApplyTemplatesTest < ActiveSupport::TestCase
    test "creates client task instances from selected templates" do
      account = accounts(:one)
      client = clients(:one)
      template = tasks(:template_one)

      assert_difference("Task.instances.count", 1) do
        created = Tasks::ApplyTemplates.call(
          account: account,
          client: client,
          template_ids: [template.id],
          start_on: Date.current + 5.days
        )

        assert_equal 1, created.size
        assert_equal client.id, created.first.client_id
        assert_equal false, created.first.is_template
        assert_equal Date.current + 5.days, created.first.due_date
      end

      assert_equal "task", Task.instances.last.calendar_events.last.event_type
    end
  end
end