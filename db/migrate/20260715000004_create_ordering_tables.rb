# frozen_string_literal: true

class CreateOrderingTables < ActiveRecord::Migration[8.1]
  def change
    create_table :orders do |t|
      t.string :uid
      t.string :name
      t.string :vertical_key, null: false, default: "generic"
      t.references :owner_account, null: false, foreign_key: { to_table: :accounts }
      t.references :participant_account, null: false, foreign_key: { to_table: :accounts }
      t.string :status, null: false, default: "draft"
      t.string :payment_status, null: false, default: "unpaid"
      t.string :production_status, null: false, default: "not_started"
      t.string :delivery_status, null: false, default: "not_ready"
      t.json :customer_snapshot
      t.json :custom_attributes

      t.timestamps

      t.index :uid, unique: true
      t.index :status
      t.index :vertical_key
    end

    create_table :order_lines do |t|
      t.references :order, null: false, foreign_key: true
      t.json :offering_snapshot, null: false
      t.integer :quantity, null: false, default: 1
      t.integer :line_total_cents, null: false, default: 0

      t.timestamps
    end

    create_table :comments do |t|
      t.references :order, null: false, foreign_key: true
      t.references :author_account, null: false, foreign_key: { to_table: :accounts }
      t.text :body, null: false

      t.timestamps
    end
  end
end
