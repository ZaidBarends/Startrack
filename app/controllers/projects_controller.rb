class ProjectsController < ApplicationController
  before_action :set_project, only: [:show, :edit, :update, :destroy]

  def index
    @projects = current_account.projects.includes(:client).order(created_at: :desc)
  end

  def show
  end

  def new
    @project = current_account.projects.new(status: "active")
  end

  def create
    @project = current_account.projects.new(project_params)

    if @project.save
      track_business_event!(
        event_type: "project.created",
        entity: @project,
        metadata: {
          title: @project.title,
          status: @project.status,
          budget_amount: @project.budget_amount
        }
      )
      apply_soft_limit_warning!(:projects_total)
      redirect_to @project, notice: "Project created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @project.update(project_params)
      track_business_event!(
        event_type: "project.updated",
        entity: @project,
        metadata: {
          title: @project.title,
          status: @project.status,
          budget_amount: @project.budget_amount
        }
      )
      redirect_to @project, notice: "Project updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    deleted_project_id = @project.id
    deleted_project_title = @project.title

    @project.destroy
    track_business_event!(
      event_type: "project.deleted",
      metadata: {
        project_id: deleted_project_id,
        title: deleted_project_title
      }
    )
    redirect_to projects_path, notice: "Project deleted successfully."
  end

  private

  def set_project
    @project = current_account.projects.find(params[:id])
  end

  def project_params
    params.expect(project: [:client_id, :title, :status, :starts_on, :ends_on, :hourly_rate, :budget_amount, :description])
  end
end
