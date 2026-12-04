# frozen_string_literal: true

module Ordering
  module Infrastructure
    module Persistence
      module Order
        class CommentRecord < ApplicationRecord
          self.table_name = "comments"

          after_create_commit :broadcast_refresh

          belongs_to :order_record, class_name: "Ordering::Infrastructure::Persistence::Order::OrderRecord", foreign_key: :order_id, inverse_of: :comments
          belongs_to :author_account, class_name: "Identity::Domain::Aggregates::Account", foreign_key: :author_account_id

          validates :body, presence: true
          validates :author_account, presence: true

          scope :chronological, -> { order(created_at: :asc) }

          def author
            author_account
          end

          def author=(value)
            self.author_account = value
          end

          def order
            order_record
          end

          def order=(value)
            self.order_record = value
          end

          def self.broadcast_refresh_for(order_record)
            return if order_record.blank?

            comment = order_record.comments.includes(:author_account).order(created_at: :desc).first
            return if comment.blank?

            ActionCable.server.broadcast(
              "order_comments_#{order_record.id}",
              {
                type: "comments_updated",
                comment_html: ApplicationController.render(partial: "ordering/orders/comment", locals: { comment: comment }),
                comment_count: order_record.comments.count
              }
            )
          end

          private

          def broadcast_refresh
            self.class.broadcast_refresh_for(order_record)
          end
        end
      end
    end
  end
end
