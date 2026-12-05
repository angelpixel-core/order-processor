module Billing
  module Infrastructure
    module Persistence
      module Invoice
        class InvoiceRecord < ApplicationRecord
          self.table_name = "billing_invoices"

          belongs_to :payment, class_name: "Payments::Infrastructure::Persistence::Payment::PaymentRecord"
          belongs_to :order, class_name: "Ordering::Infrastructure::Persistence::Order::OrderRecord", foreign_key: :order_id
          has_many :credit_note_records, class_name: "Billing::Infrastructure::Persistence::Invoice::CreditNoteRecord", foreign_key: :invoice_id, dependent: :destroy
        end
      end
    end
  end
end
