# frozen_string_literal: true

class CreateIdentityTables < ActiveRecord::Migration[8.1]
  def change
    create_table :tenants do |t|
      t.string :name, null: false
      t.string :slug, null: false

      t.timestamps

      t.index :slug, unique: true
    end

    create_table :organizations do |t|
      t.references :tenant, null: false, foreign_key: true
      t.string :name, null: false
      t.string :slug, null: false

      t.timestamps

      t.index %i[tenant_id slug], unique: true
    end

    create_table :accounts do |t|
      t.references :organization, foreign_key: true
      t.string :email, null: false
      t.string :name, null: false
      t.string :role, null: false

      t.timestamps

      t.index %i[email role], unique: true
      t.index :role
    end

    create_table :users do |t|
      t.string :email, null: false
      t.string :name, null: false
      t.string :access_state, null: false, default: "active"
      t.json :notification_settings, null: false
      t.string :preferred_locale
      t.string :timezone
      t.datetime :invited_at
      t.datetime :verified_at
      t.datetime :suspended_at
      t.datetime :deactivated_at

      t.timestamps

      t.index :email, unique: true
      t.index :access_state
    end

    create_table :memberships do |t|
      t.references :user, null: false, foreign_key: true
      t.references :account, null: false, foreign_key: true
      t.string :role, null: false

      t.timestamps

      t.index %i[user_id account_id], unique: true
      t.index %i[account_id role]
    end
  end
end
