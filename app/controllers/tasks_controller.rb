class TasksController < ApplicationController
  before_action :require_user_authentication!
  before_action :ensure_tasks_feature_enabled!
  before_action :set_client
  before_action :set_task, only: [:edit, :update, :destroy]

  def index
    @tasks = @client.tasks.instances.order(due_date: :asc, created_at: :desc)
  end

  def templates
    @templates = current_account.tasks.templates.order(:template_category, :title)
  end

  def new
    @task = current_account.tasks.new(client: @client, status: "todo", priority: "medium")
  end

  def create
    @task = current_account.tasks.new(task_params.merge(client: @client))

    if @task.save
      Tasks::SyncCalendarEvent.call(task: @task)
      redirect_to client_tasks_path(@client), notice: "Task created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @task.update(task_params)
      Tasks::SyncCalendarEvent.call(task: @task)
      redirect_to client_tasks_path(@client), notice: "Task updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @task.update!(status: "archived", archived_at: Time.current)
    Tasks::SyncCalendarEvent.call(task: @task)
    redirect_to client_tasks_path(@client), notice: "Task archived successfully."
  end

  def bulk_apply_templates
    start_on = params[:start_on].present? ? Date.parse(params[:start_on]) : nil

    created_tasks = Tasks::ApplyTemplates.call(
      account: current_account,
      client: @client,
      template_ids: params[:template_ids],
      start_on: start_on
    )

    redirect_to client_tasks_path(@client), notice: "Applied #{created_tasks.size} template task(s)."
  rescue ArgumentError
    redirect_to templates_client_tasks_path(@client), alert: "Invalid date provided."
  end

  private

  def set_client
    @client = current_account.clients.find(params[:client_id])
  end

  def set_task
    @task = @client.tasks.find(params[:id])
  end

  def task_params
    params.expect(task: [
      :project_id,
      :title,
      :description,
      :status,
      :priority,
      :due_date,
      :estimated_duration_minutes,
      :is_template,
      :template_category,
      :scheduled_start_at,
      :scheduled_end_at
    ])
  end

  def ensure_tasks_feature_enabled!
    return if feature_enabled?(:client_tasks)

    redirect_to dashboard_path, alert: "Tasks are currently disabled for your workspace."
  end
end