require "test_helper"

class ProjectsFlowTest < ActionDispatch::IntegrationTest
  test "lists projects" do
    get projects_path

    assert_response :success
    assert_includes response.body, projects(:one).title
  end

  test "creates updates and deletes project" do
    assert_difference("Project.count", 1) do
      post projects_path, params: {
        project: {
          client_id: clients(:one).id,
          title: "New Project",
          status: "active",
          starts_on: Date.current,
          ends_on: Date.current + 7,
          hourly_rate: 90,
          budget_amount: 50_000,
          description: "Project from test"
        }
      }
    end

    project = Project.order(:id).last
    assert_redirected_to project_path(project)

    patch project_path(project), params: {
      project: { status: "completed" }
    }
    assert_redirected_to project_path(project)
    assert_equal "completed", project.reload.status

    assert_difference("Project.count", -1) do
      delete project_path(project)
    end

    assert_redirected_to projects_path
  end
end
