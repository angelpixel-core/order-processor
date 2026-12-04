module Payments
  module Infrastructure
    module Persistence
      module Payment
        class PaymentRecord < ApplicationRecord
          self.table_name = "payments"

          validates :order_id, presence: true
          validates :status, presence: true, inclusion: { in: STATUSES }
          has_one_attached :invoice_document
          has_many :payment_attempts, class_name: "Payments::Infrastructure::Persistence::Payment::PaymentAttemptRecord", foreign_key: :payment_id, dependent: :destroy
          has_one :payment_method_reference, class_name: "Payments::Infrastructure::Persistence::Payment::PaymentMethodReferenceRecord", foreign_key: :payment_id, dependent: :destroy
          has_many :refunds, class_name: "Payments::Infrastructure::Persistence::Refund::RefundRecord", foreign_key: :payment_id, dependent: :destroy
          has_many :payment_webhook_events, class_name: "Payments::Infrastructure::Persistence::Webhook::Event::PaymentWebhookEventRecord", foreign_key: :payment_id, dependent: :nullify
          has_many :payment_notification_intents, class_name: "Payments::Infrastructure::Persistence::Payment::PaymentNotificationIntentRecord", foreign_key: :payment_id, dependent: :destroy
          has_many :payment_invoice_delivery_intents, class_name: "Payments::Infrastructure::Persistence::Payment::PaymentInvoiceDeliveryIntentRecord", foreign_key: :payment_id, dependent: :destroy

          ACTIVE_STATUSES = Payments::Domain::ValueObjects::PaymentStatus::ACTIVE_STATUSES
          TERMINAL_STATUSES = Payments::Domain::ValueObjects::PaymentStatus::TERMINAL_STATUSES
          STATUSES = Payments::Domain::ValueObjects::PaymentStatus::ALLOWED_VALUES

          before_validation :normalize_provider
          before_validation :normalize_currency

          validates :status, presence: true, inclusion: { in: STATUSES }
          validates :provider, presence: true
          validates :idempotency_key, presence: true, uniqueness: true
          validates :amount_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
          validates :currency, presence: true
          validates :provider_reference, uniqueness: true, allow_nil: true
          validate :only_one_active_payment_per_order, on: :create

          scope :active, -> { where(status: ACTIVE_STATUSES) }

          def active?
            status_object.active?
          end

          def succeeded?
            status_object.succeeded?
          end

          def webhook_events
            associated_events = payment_webhook_events.order(created_at: :desc).to_a
            legacy_events = Payments::Infrastructure::Persistence::Webhook::Event::PaymentWebhookEventRecord.where(provider: provider).select { |event| event.references_payment?(self) }

            (associated_events + legacy_events).uniq(&:id).sort_by(&:created_at).reverse
          end

          def invoice_generated?
            invoice_generated_at.present?
          end

          def current_payment_method_type
            payment_method_reference&.method_type_object
          end

          def status_object
            Payments::Domain::ValueObjects::PaymentStatus.new(status)
          end

          def idempotency_key_object
            Payments::Domain::ValueObjects::IdempotencyKey.new(idempotency_key)
          end

          def provider_reference_object
            return if provider_reference.blank?

            Payments::Domain::ValueObjects::PaymentProviderReference.new(provider_reference)
          end

          def normalize_provider
            self.provider = provider.to_s.strip.presence || "fake"
          end

          def normalize_currency
            self.currency = currency.to_s.strip.upcase.presence || "USD"
          end

          def only_one_active_payment_per_order
            return unless active?
            return if order_id.blank?
            return unless self.class.where(order_id: order_id).active.exists?

            errors.add(:base, "Order already has an active payment")
          end
        end
      end
    end
  end
end
