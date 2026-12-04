# frozen_string_literal: true

module Payments
  module Domain
    module Repositories
      class PaymentRepository
        def self.find_by_id(id)
          Payments::Domain::Aggregates::Payment.find_by(id: id.to_s)
        end

        def self.find_by_provider_reference(provider_reference)
          Payments::Domain::Aggregates::Payment.find_by(provider_reference: provider_reference.to_s)
        end

        def self.find_active_by_order(order_or_id)
          order_id = order_or_id.respond_to?(:id) ? order_or_id.id : order_or_id
          Payments::Infrastructure::Persistence::Payment::PaymentRecord
            .where(order_id: order_id)
            .active
            .order(created_at: :desc)
            .first
        end

        def self.find_active_by_project(project)
          find_active_by_order(project)
        end
      end
    end
  end
end
