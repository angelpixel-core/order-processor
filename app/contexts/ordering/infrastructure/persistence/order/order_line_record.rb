# frozen_string_literal: true

module Ordering
  module Infrastructure
    module Persistence
      module Order
        class OrderLineRecord < ApplicationRecord
          self.table_name = "order_lines"

          belongs_to :order_record, class_name: "Ordering::Infrastructure::Persistence::Order::OrderRecord", foreign_key: :order_id, inverse_of: :order_line_records

          def offer_variant
            @offer_variant ||= begin
              variant_id = offering_snapshot.fetch("offer_variant_id", offering_snapshot.fetch("offering_id", nil))
              Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by(id: variant_id) ||
                Struct.new(:name, :description, :price_cents, :metadata).new(
                  offering_snapshot["name"],
                  offering_snapshot["description"],
                  offering_snapshot["price_cents"],
                  offering_snapshot["metadata"] || {}
                )
            end
          end

          def offer_variant_id
            offering_snapshot["offer_variant_id"] || offering_snapshot["offering_id"]
          end

          def offer_variant_name
            offer_variant.name
          end

          def offer_variant_price_cents
            offer_variant.price_cents
          end
        end
      end
    end
  end
end
