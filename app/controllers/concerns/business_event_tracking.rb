module BusinessEventTracking
  extend ActiveSupport::Concern

  private

  def track_business_event!(event_type:, entity: nil, metadata: {})
    event = current_account.business_events.create!(
      event_type: event_type,
      entity: entity,
      metadata: normalized_event_metadata(metadata).merge(
        "controller" => controller_name,
        "action" => action_name
      ),
      occurred_at: Time.current
    )

    ActiveSupport::Notifications.instrument(
      "business_event.tracked",
      event_type: event.event_type,
      account_id: current_account.id,
      entity_type: event.entity_type,
      entity_id: event.entity_id,
      metadata: event.metadata
    )

    event
  end

  def normalized_event_metadata(metadata)
    return {} if metadata.blank?

    metadata.to_h.deep_stringify_keys
  end
end