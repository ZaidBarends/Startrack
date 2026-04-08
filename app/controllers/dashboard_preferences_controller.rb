class DashboardPreferencesController < ApplicationController
  before_action :require_user_authentication!

  def edit
    @widget_options = [
      { key: "soft_limits", label: "Soft Limit Warnings", description: "Show plan usage warnings" },
      { key: "at_risk", label: "At-Risk Indicators", description: "Overdue invoices and unsigned contracts" },
      { key: "kpi_trends", label: "KPI Trends", description: "30-day percentage trends" },
      { key: "financial", label: "Financial Summary", description: "Revenue, outstanding, expenses, profit" },
      { key: "usage", label: "Usage Metrics", description: "Monthly invoices/contracts, clients, projects" }
    ]
    @visible_widgets = current_user.get_dashboard_preferences[:visible_widgets] || []
    @widget_order = current_user.get_dashboard_preferences[:widget_order] || []
  end

  def update
    if params[:action_intent] == "reset"
      current_user.reset_dashboard_preferences
      current_user.save!
      redirect_to edit_dashboard_preferences_path, notice: "Dashboard preferences reset to defaults."
      return
    end

    prefs = dashboard_preferences_params
    current_user.update(dashboard_preferences: prefs)
    current_user.instance_variable_set(:@dashboard_preferences_cache, nil)
    redirect_to dashboard_path, notice: "Dashboard preferences updated successfully."
  end

  def reset
    current_user.reset_dashboard_preferences
    current_user.save!
    redirect_to edit_dashboard_preferences_path, notice: "Dashboard preferences reset to defaults."
  end

  private

  def dashboard_preferences_params
    params.require(:dashboard_preferences).permit(
      visible_widgets: [],
      widget_order: []
    )
  end
end
