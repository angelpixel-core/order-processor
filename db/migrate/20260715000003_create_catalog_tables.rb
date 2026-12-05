# frozen_string_literal: true

class CreateCatalogTables < ActiveRecord::Migration[8.1]
  def change
    create_table :offers do |t|
      t.string :key, null: false
      t.string :name, null: false
      t.text :description, null: false
      t.string :vertical_key, null: false, default: "generic"
      t.json :input_schema
      t.boolean :active, null: false, default: true

      t.timestamps

      t.index :key, unique: true
      t.index :name, unique: true
      t.index :vertical_key
    end

    create_table :offer_item_types do |t|
      t.string :key, null: false
      t.string :name, null: false
      t.text :description, null: false
      t.string :input_kind, null: false, default: "selection"
      t.boolean :active, null: false, default: true

      t.timestamps

      t.index :key, unique: true
      t.index :name, unique: true
    end

    create_table :offer_item_type_assignments do |t|
      t.references :offer, null: false, foreign_key: true
      t.references :offer_item_type, null: false, foreign_key: true
      t.boolean :required, null: false, default: false
      t.integer :position, null: false, default: 0
      t.integer :min_selections
      t.integer :max_selections

      t.timestamps

      t.index %i[offer_id offer_item_type_id], name: :index_offer_item_type_assignments_on_offer_and_item_type, unique: true
      t.index %i[offer_id position], name: :index_offer_item_type_assignments_on_offer_id_and_position
    end

    create_table :offer_variants do |t|
      t.references :offer, null: false, foreign_key: true
      t.references :offer_item_type, null: false, foreign_key: true
      t.string :key, null: false
      t.string :name, null: false
      t.text :description, null: false
      t.integer :price_cents, null: false, default: 0
      t.json :metadata
      t.integer :position, null: false, default: 0
      t.boolean :active, null: false, default: true

      t.timestamps

      t.index %i[offer_id key], name: :index_offer_variants_on_offer_id_and_key, unique: true
      t.index %i[offer_id offer_item_type_id position], name: :index_offer_variants_on_offer_item_type_and_position
      t.index :name
    end
  end
end
