# frozen_string_literal: true

module Ordering
  module Infrastructure
    module Persistence
      module Order
        class OrderRecord < ApplicationRecord
          include AASM

          self.table_name = "orders"

          belongs_to :owner, class_name: "Identity::Domain::Aggregates::Account", foreign_key: :owner_account_id
          belongs_to :participant, class_name: "Identity::Domain::Aggregates::Account", foreign_key: :participant_account_id
          has_many :order_line_records, class_name: "Ordering::Infrastructure::Persistence::Order::OrderLineRecord", foreign_key: :order_id, dependent: :destroy, inverse_of: :order_record
          has_many :payments, class_name: "Payments::Infrastructure::Persistence::Payment::PaymentRecord", foreign_key: :order_id, primary_key: :id, dependent: :destroy
          has_many :comments, class_name: "Ordering::Infrastructure::Persistence::Order::CommentRecord", foreign_key: :order_id, dependent: :destroy, inverse_of: :order_record

          before_validation :enrich_vertical_metadata
          after_update_commit :broadcast_status_badge

          scope :for_budget_summary, lambda {
            left_outer_joins(:order_line_records)
              .select(<<~SQL.squish)
                orders.*,
                COALESCE(SUM(order_lines.line_total_cents), 0) AS total_budget_cents
              SQL
              .group("orders.id")
          }

          aasm column: :status do
            state :draft, initial: true
            state :placed
            state :confirmed
            state :completed
            state :cancelled

            event :submit do
              transitions from: :draft, to: :placed
            end

            event :accept do
              transitions from: :placed, to: :confirmed
            end

            event :complete do
              transitions from: :confirmed, to: :completed
            end

            event :cancel do
              transitions from: %i[placed confirmed], to: :cancelled
            end

            event :reopen do
              transitions from: :cancelled, to: :draft
            end
          end

          validates :name, presence: true, if: :submitted?
          validates :vertical_key, presence: true
          validate :validate_custom_attributes_against_schema

          def self.broadcast_status_badge_for(order_id)
            find_by(id: order_id)&.broadcast_status_badge!
          end

          def offer_variants
            order_line_records.map(&:offer_variant).compact
          end

          def total_budget_cents
            self[:total_budget_cents].presence || order_line_records.sum(&:line_total_cents)
          end

          def submitted?
            placed? || confirmed? || completed? || cancelled?
          end

          def active_payment
            payments.active.order(created_at: :desc).first
          end

          def latest_payment
            payments.order(created_at: :desc).first
          end

          def latest_succeeded_payment
            payments.where(status: "succeeded").order(created_at: :desc).first
          end

          def payment_paid?
            latest_succeeded_payment.present?
          end

          def refund_request_pending?
            payments.joins(:refunds).merge(Payments::Domain::Entities::Refund.refund_pending).exists?
          end

          def refund_request_processing?
            payments.joins(:refunds).merge(Payments::Domain::Entities::Refund.refund_processing).exists?
          end

          def refund_request_processed?
            refund_request_processing?
          end

          def refund_request_refunded?
            payments.joins(:refunds).merge(Payments::Domain::Entities::Refund.refunded).exists?
          end

          def refund_request_failed?
            payments.joins(:refunds).merge(Payments::Domain::Entities::Refund.failed).exists?
          end

          def payment_flow_blocked?
            refund_request_pending? || refund_request_processing? || refund_request_refunded?
          end

          def can_accept_order?
            placed? && payment_paid? && !payment_flow_blocked?
          end

          def can_cancel_order?
            (placed? || confirmed?) && !payment_paid? && !payment_flow_blocked?
          end

          def can_reopen_order?
            cancelled?
          end

          def can_request_refund?
            (placed? || confirmed?) && payment_paid? && !refund_request_pending? && !refund_request_processing? && !refund_request_refunded?
          end

          def pending?
            placed?
          end

          def in_progress?
            confirmed?
          end

          def delivered?
            delivery_status == "delivered"
          end

          def status_badge_text
            return "Borrador" if draft?
            return "Pendiente" if placed?
            return "En progreso" if confirmed?
            return "Cancelado" if cancelled?

            "Completado"
          end

          def status_badge_class
            return "text-bg-warning" if draft?
            return "text-bg-secondary" if placed?
            return "text-bg-info" if confirmed?
            return "text-bg-danger" if cancelled?

            "text-bg-success"
          end

          def status_badge_dom_id
            ActionView::RecordIdentifier.dom_id(self, :status_badge)
          end

          def payment_status_for_listing
            latest_payment&.status.presence || (draft? ? "unpaid" : "pending")
          end

          def payment_badge_text
            return "Solicitud de reembolso" if refund_request_pending?
            return "Reembolso en proceso" if refund_request_processing?
            return "Reembolsado" if refund_request_refunded?
            return "Reembolso rechazado" if refund_request_failed?

            case payment_status_for_listing
            when "unpaid"
              "Sin pago"
            when "pending"
              "Pago pendiente"
            when "processing"
              "Pago en proceso"
            when "succeeded"
              "Pagado"
            when "failed"
              "Pago fallido"
            when "canceled"
              "Pago cancelado"
            when "refunded"
              "Reembolsado"
            else
              payment_status_for_listing.to_s.humanize
            end
          end

          def payment_badge_class
            return "text-bg-warning" if refund_request_pending?
            return "text-bg-info" if refund_request_processing?

            case payment_status_for_listing
            when "unpaid", "pending"
              "text-bg-secondary"
            when "processing"
              "text-bg-info"
            when "succeeded", "refunded"
              "text-bg-success"
            when "failed", "canceled"
              "text-bg-danger"
            else
              "text-bg-secondary"
            end
          end

          def custom_attributes_hash
            (custom_attributes.presence || {}).stringify_keys
          end

          def vertical_schema
            offer = offer_variants.first&.offer
            Catalog::Domain::Verticals::SchemaRegistry.schema_for(vertical_key: vertical_key, offer: offer)
          end

          def sync_order_listing!
            self
          end

          def raw_footage_url=(value)
            attrs = custom_attributes_hash.dup
            attrs["source_url"] = value
            self.custom_attributes = attrs
          end

          def raw_footage_url
            custom_attributes_hash["source_url"]
          end

          def raw_footage_metadata_hash
            custom_attributes_hash["media_metadata"].presence || {}
          end

          def raw_footage_provider
            raw_footage_metadata_hash["provider"]
          end

          def raw_footage_embed_url(parent_host: nil)
            embed_url = raw_footage_metadata_hash["embed_url"]
            return embed_url unless raw_footage_provider == "twitch"

            embed_url&.gsub("{parent}", parent_host.presence || "localhost")
          end

          def raw_footage_social_preview?
            %w[instagram tiktok].include?(raw_footage_provider)
          end

          def raw_footage_thumbnail_url
            raw_footage_metadata_hash["thumbnail_url"]
          end

          def raw_footage_aspect_ratio
            raw_footage_metadata_hash["aspect_ratio"].presence || "16 / 9"
          end

          def raw_footage_watch_url
            raw_footage_metadata_hash["watch_url"].presence || raw_footage_url
          end

          def raw_footage_previewable?
            raw_footage_provider.present? && (raw_footage_embed_url.present? || raw_footage_social_preview?)
          end

          def payment_history_html
            ApplicationController.render(
              partial: "ordering/orders/payment_history",
              locals: {
                project: self,
                payments: payments.includes(:payment_attempts, :refunds).order(created_at: :desc)
              }
            )
          end

          def broadcast_status_badge!
            current_order = reload

            ActionCable.server.broadcast(
              "order_status_#{id}",
              {
                type: "status_updated",
                order_id: id,
                status_badge_html: ApplicationController.render(partial: "ordering/orders/status_badge", locals: { project: current_order }),
                payment_badge_html: ApplicationController.render(partial: "ordering/orders/workspace_order_payment_badge", locals: { project: current_order }),
                payment_history_html: current_order.payment_history_html
              }
            )
          end

          private

          def enrich_vertical_metadata
            return unless vertical_key == "media_editing"

            source_url = custom_attributes_hash["source_url"].to_s.strip
            return if source_url.blank?

            extracted = Parsers::Verticals::MediaEditing::UrlMetadataParser.extract(source_url)
            attrs = custom_attributes_hash.dup
            attrs["media_metadata"] = extracted.presence
            self.custom_attributes = attrs
          end

          def validate_custom_attributes_against_schema
            result = Catalog::Domain::Services::CustomAttributesValidator.validate(
              attributes: custom_attributes_hash,
              schema: vertical_schema,
              strict: submitted?
            )
            return if result.success?

            Array(result.data[:errors]).each { |msg| errors.add(:base, msg) }
          end

          def broadcast_status_badge
            return unless previous_changes.key?("status")

            broadcast_status_badge!
          end
        end
      end
    end
  end
end
