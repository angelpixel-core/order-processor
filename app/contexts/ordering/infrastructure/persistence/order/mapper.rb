# frozen_string_literal: true

module Ordering
  module Infrastructure
    module Persistence
      module Order
        class Mapper
          def to_domain(record)
            custom_attrs = record.custom_attributes.presence || {}
            Ordering::Domain::Aggregates::Order.new(
              id: record.id,
              uid: record.uid,
              vertical_key: record.vertical_key,
              custom_attributes: custom_attrs,
              customer_snapshot: record.customer_snapshot,
              line_items: record.order_line_records.map do |line_record|
                {
                  offering_snapshot: line_record.offering_snapshot,
                  quantity: line_record.quantity
                }
              end,
              source_video: custom_attrs.key?("source_url") ? {
                source_url: custom_attrs["source_url"],
                editing_instructions: custom_attrs["editing_instructions"]
              } : nil,
              status: record.status,
              payment_status: record.payment_status,
              production_status: record.production_status,
              delivery_status: record.delivery_status
            )
          end

          def write(order, record)
            record.uid = order.uid&.to_s
            record.vertical_key = order.vertical_key.to_s.presence || "generic"
            record.custom_attributes = (record.custom_attributes.presence || {}).merge(order.custom_attributes || {})
            record.customer_snapshot = order.customer_snapshot&.to_h
            record.status = order.status.to_s
            record.payment_status = order.payment_status.to_s
            record.production_status = order.production_status.to_s
            record.delivery_status = order.delivery_status.to_s
            if order.source_video.present?
              attrs = (record.custom_attributes.presence || {}).dup
              attrs["source_url"] = order.source_video.source_url&.to_s
              attrs["editing_instructions"] = order.source_video.editing_instructions&.to_s
              record.custom_attributes = attrs
            end
            record
          end

          def sync_children!(order, record)
            sync_order_lines!(order, record)
          end

          private

          def sync_order_lines!(order, record)
            record.order_line_records.destroy_all
            order.line_items.each do |line|
              record.order_line_records.create!(
                offering_snapshot: line.offering_snapshot.to_h,
                quantity: line.quantity,
                line_total_cents: line.line_total_cents
              )
            end
          end
        end
      end
    end
  end
end
