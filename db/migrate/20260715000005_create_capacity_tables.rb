# frozen_string_literal: true

class CreateCapacityTables < ActiveRecord::Migration[8.1]
  def change
    create_table :capacity_reservations do |t|
      t.references :order, null: false, foreign_key: true, index: { unique: true }
      t.integer :units, null: false
      t.string :status, null: false, default: "reserved"
      t.datetime :expires_at
      t.datetime :committed_at
      t.datetime :released_at
      t.datetime :expired_at

      t.timestamps

      t.index :status
      t.index :expires_at
    end
  end
end
