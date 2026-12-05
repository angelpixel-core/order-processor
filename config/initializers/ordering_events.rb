# frozen_string_literal: true

Rails.application.config.to_prepare do
  ActiveSupport::Notifications.unsubscribe("payments.order_status_changed")

  ActiveSupport::Notifications.subscribe("payments.order_status_changed") do |_name, _started, _finished, _unique_id, payload|
    order_id = payload[:order_id]
    next if order_id.blank?

    Ordering::Infrastructure::Persistence::Order::OrderRecord.broadcast_status_badge_for(order_id)
  end
end
