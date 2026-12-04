# frozen_string_literal: true

module Fulfillment
  module Infrastructure
    module Persistence
      module Order
        class Repository < Fulfillment::Domain::Repositories::Order::Contract
          def find_for_show(id)
            Ordering::Infrastructure::Persistence::Order::OrderRecord
              .includes(:owner, :participant, :order_line_records, comments: :author_account)
              .find(id)
          end

          def find_for_edit(owner, id)
            Ordering::Infrastructure::Persistence::Order::OrderRecord
              .includes(:order_line_records)
              .where(owner_account_id: owner.id)
              .find(id)
          end

          def find_for_workspace_action(participant, id)
            Ordering::Infrastructure::Persistence::Order::OrderRecord
              .where(participant_account_id: participant.id)
              .find(id)
          end

          def find_or_create_draft_for_owner(owner, participant)
            Ordering::Infrastructure::Persistence::Order::OrderRecord
              .where(owner_account_id: owner.id)
              .draft
              .order(created_at: :desc)
              .first ||
              Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
                owner_account_id: owner.id,
                participant_account_id: participant.id,
                status: :draft
              )
          end

          def replace_selections(order, selections)
            order.order_line_records.delete_all

            selections.each do |selection|
              variant = resolve_offer_variant(selection)
              quantity = selection.fetch(:quantity).to_i
              order.order_line_records.create!(
                offering_snapshot: {
                  "offer_variant_id" => variant.id,
                  "offer_id" => variant.offer_id,
                  "key" => variant.key,
                  "name" => variant.name,
                  "description" => variant.description,
                  "price_cents" => variant.price_cents,
                  "metadata" => variant.metadata || {}
                },
                quantity: quantity,
                line_total_cents: variant.price_cents * quantity
              )
            end
          end

          private

          def resolve_offer_variant(selection)
            variant_id = selection[:offer_variant_id].presence || selection[:video_type_id].presence
            raise KeyError, "offer variant id is required" if variant_id.blank?

            Catalog::Infrastructure::Persistence::OfferVariantRecord.find(variant_id)
          end
        end
      end
    end
  end
end
