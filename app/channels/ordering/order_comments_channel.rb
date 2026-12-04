module Ordering
  class OrderCommentsChannel < ApplicationCable::Channel
    def subscribed
      order_id = params[:order_id].presence || params[:project_id].presence
      reject unless order_id.present?

      stream_from "order_comments_#{order_id}"
    end
  end
end

OrderCommentsChannel = Ordering::OrderCommentsChannel
