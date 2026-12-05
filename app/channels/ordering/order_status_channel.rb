module Ordering
  class OrderStatusChannel < ApplicationCable::Channel
    def subscribed
      order_id = params[:order_id].presence || params[:project_id].presence
      reject unless order_id.present?

      stream_from "order_status_#{order_id}"
    end
  end
end

OrderStatusChannel = Ordering::OrderStatusChannel
