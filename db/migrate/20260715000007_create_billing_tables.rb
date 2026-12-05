# frozen_string_literal: true

class CreateBillingTables < ActiveRecord::Migration[8.1]
  def change
    create_table :billing_invoices do |t|
      t.references :order, null: false, foreign_key: true
      t.references :payment, null: false, foreign_key: true
      t.string :number, null: false
      t.string :order_name, null: false
      t.string :recipient_name, null: false
      t.string :recipient_email, null: false
      t.string :status, null: false, default: "issued"
      t.string :content_type, null: false, default: "text/html"
      t.text :content, null: false
      t.json :lines_json, null: false
      t.json :billing_identity_json
      t.integer :tax_amount_cents, null: false, default: 0
      t.integer :total_cents, null: false, default: 0
      t.datetime :issued_at, null: false
      t.datetime :paid_at

      t.timestamps

      t.index :number, unique: true
    end

    create_table :billing_credit_notes do |t|
      t.references :invoice, null: false, foreign_key: { to_table: :billing_invoices }
      t.string :number, null: false
      t.integer :amount_cents, null: false, default: 0
      t.string :reason, null: false
      t.string :status, null: false, default: "issued"
      t.datetime :issued_at, null: false

      t.timestamps

      t.index :number, unique: true
    end
  end
end
