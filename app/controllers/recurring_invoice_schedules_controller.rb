class RecurringInvoiceSchedulesController < ApplicationController
  before_action :set_schedule, only: [:edit, :update, :destroy, :run_now, :pause, :resume]

  def index
    @schedules = current_account.recurring_invoice_schedules.includes(:source_invoice).order(created_at: :desc)
  end

  def new
    @schedule = current_account.recurring_invoice_schedules.new(
      frequency: :monthly,
      interval_count: 1,
      payment_terms_days: 14,
      next_run_on: Date.current
    )
  end

  def create
    @schedule = current_account.recurring_invoice_schedules.new(schedule_params)

    if @schedule.save
      track_business_event!(
        event_type: "recurring.schedule_created",
        entity: @schedule,
        metadata: {
          name: @schedule.name,
          frequency: @schedule.frequency,
          next_run_on: @schedule.next_run_on
        }
      )
      redirect_to recurring_invoice_schedules_path, notice: "Recurring schedule created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @schedule.update(schedule_params)
      track_business_event!(
        event_type: "recurring.schedule_updated",
        entity: @schedule,
        metadata: {
          name: @schedule.name,
          frequency: @schedule.frequency,
          next_run_on: @schedule.next_run_on
        }
      )
      redirect_to recurring_invoice_schedules_path, notice: "Recurring schedule updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    schedule_id = @schedule.id
    schedule_name = @schedule.name

    @schedule.destroy
    track_business_event!(
      event_type: "recurring.schedule_deleted",
      metadata: {
        recurring_schedule_id: schedule_id,
        name: schedule_name
      }
    )
    redirect_to recurring_invoice_schedules_path, notice: "Recurring schedule deleted successfully."
  end

  def run_now
    unless feature_enabled?(:recurring_generation)
      redirect_to recurring_invoice_schedules_path, alert: "Recurring invoice generation is currently unavailable."
      return
    end

    generated_invoice = Invoices::GenerateFromSchedule.call(schedule: @schedule)

    if generated_invoice.present?
      redirect_to invoice_path(generated_invoice), notice: "Recurring invoice generated successfully."
    else
      redirect_to recurring_invoice_schedules_path, alert: "No invoice was generated for this schedule."
    end
  end

  def pause
    @schedule.update!(status: :paused)
    track_business_event!(event_type: "recurring.schedule_paused", entity: @schedule, metadata: { name: @schedule.name })
    redirect_to recurring_invoice_schedules_path, notice: "Recurring schedule paused."
  end

  def resume
    @schedule.update!(status: :active)
    track_business_event!(event_type: "recurring.schedule_resumed", entity: @schedule, metadata: { name: @schedule.name })
    redirect_to recurring_invoice_schedules_path, notice: "Recurring schedule resumed."
  end

  private

  def set_schedule
    @schedule = current_account.recurring_invoice_schedules.find(params[:id])
  end

  def schedule_params
    params.expect(recurring_invoice_schedule: [
      :source_invoice_id,
      :name,
      :frequency,
      :interval_count,
      :payment_terms_days,
      :next_run_on,
      :ends_on,
      :status,
      :auto_send
    ])
  end
end