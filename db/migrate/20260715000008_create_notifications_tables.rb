# frozen_string_literal: true

class CreateNotificationsTables < ActiveRecord::Migration[8.1]
  def change
    create_table :notifications do |t|
      t.references :order, null: false, foreign_key: true
      t.references :account, null: false, foreign_key: true
      t.string :kind, null: false
      t.text :body, null: false
      t.datetime :read_at
      t.datetime :delivered_at

      t.timestamps

      t.index :kind
    end
  end
end
