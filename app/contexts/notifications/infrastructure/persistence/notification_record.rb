# frozen_string_literal: true

module Notifications
  module Infrastructure
    module Persistence
      class NotificationRecord < ApplicationRecord
        self.table_name = "notifications"

        after_save :broadcast_refresh, if: :should_broadcast_refresh?

        belongs_to :account, class_name: "Identity::Domain::Aggregates::Account", foreign_key: :account_id
        belongs_to :order_record, class_name: "Ordering::Infrastructure::Persistence::Order::OrderRecord", foreign_key: :order_id, optional: true

        scope :read, -> { where.not(read_at: nil) }
        scope :unread, -> { where(read_at: nil) }
        scope :for_pm, -> { joins(:account).where(accounts: { role: "pm" }) }
        scope :for_client, -> { joins(:account).where(accounts: { role: "client" }) }

        validates :order_id, presence: true
        validates :kind, presence: true
        validates :body, presence: true
        validates :account, presence: true

        def mark_as_read!
          update!(read_at: Time.current)
        end

        def recipient
          account
        end

        def project
          order_record
        end

        def self.broadcast_refresh_for(recipient, notification: nil)
          return if recipient.blank?

          stream_name = notification_stream_name(recipient)
          return if stream_name.blank?

          ActionCable.server.broadcast(
            stream_name,
            {
              type: "notifications_updated",
              order_id: notification&.order_id,
              kind: notification&.kind
            }
          )
        end

        def self.notification_stream_name(recipient)
          return "pm_notifications" if recipient.respond_to?(:pm?) && recipient.pm?
          return "client_notifications" if recipient.respond_to?(:client?) && recipient.client?

          nil
        end

        private

        def broadcast_refresh
          self.class.broadcast_refresh_for(recipient, notification: self)
        end

        def should_broadcast_refresh?
          previously_new_record? || saved_change_to_read_at?
        end
      end
    end
  end
end
