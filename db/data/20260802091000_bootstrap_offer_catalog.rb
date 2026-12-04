# frozen_string_literal: true

class BootstrapOfferCatalog < ActiveRecord::Migration[8.1]
  MEDIA_EDITING_INPUT_SCHEMA = [
    {
      "key" => "source_url",
      "label" => "Source media URL",
      "type" => "url",
      "required" => true,
      "placeholder" => "https://...",
      "parser" => "media_url"
    },
    {
      "key" => "editing_instructions",
      "label" => "Editing instructions",
      "type" => "textarea",
      "required" => false,
      "placeholder" => "Describe pacing, aspect ratio, or specific cuts..."
    }
  ].freeze

  ECOMMERCE_INPUT_SCHEMA = [
    {
      "key" => "sku",
      "label" => "Product SKU",
      "type" => "text",
      "required" => true,
      "placeholder" => "SKU-001"
    },
    {
      "key" => "product_url",
      "label" => "Reference URL",
      "type" => "url",
      "required" => false,
      "placeholder" => "https://store.example.com/item"
    },
    {
      "key" => "notes",
      "label" => "Fulfillment notes",
      "type" => "textarea",
      "required" => false,
      "placeholder" => "Color, size, or packaging notes..."
    }
  ].freeze

  def up
    bootstrap_media_editing_offer!
    bootstrap_ecommerce_offer!
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end

  private

  def bootstrap_media_editing_offer!
    offer = bootstrap_offer!(
      key: "video_editing",
      name: "Video Editing",
      description: "Video editing services",
      vertical_key: "media_editing",
      input_schema: MEDIA_EDITING_INPUT_SCHEMA
    )
    item_type = bootstrap_offer_item_type!(
      key: "video_type",
      name: "Deliverable Format",
      description: "Selectable video editing deliverable"
    )

    bootstrap_offer_item_type_assignment!(
      offer: offer,
      offer_item_type: item_type,
      required: true,
      position: 1,
      min_selections: 1,
      max_selections: 10
    )

    [
      { key: "social_cut", name: "Social Cut", description: "Short-form edit for social channels", price_cents: 15_000, metadata: { "output_format" => "mp4" }, position: 1 },
      { key: "highlight_reel", name: "Highlight Reel", description: "Polished highlight package", price_cents: 25_000, metadata: { "output_format" => "mp4" }, position: 2 }
    ].each do |variant|
      bootstrap_offer_variant!(offer: offer, offer_item_type: item_type, **variant)
    end
  end

  def bootstrap_ecommerce_offer!
    offer = bootstrap_offer!(
      key: "custom_merch_order",
      name: "Custom Merch Order",
      description: "On-demand physical merchandise fulfillment",
      vertical_key: "ecommerce",
      input_schema: ECOMMERCE_INPUT_SCHEMA
    )
    item_type = bootstrap_offer_item_type!(
      key: "fulfillment_tier",
      name: "Fulfillment Tier",
      description: "Selectable fulfillment and packaging tier"
    )

    bootstrap_offer_item_type_assignment!(
      offer: offer,
      offer_item_type: item_type,
      required: true,
      position: 1,
      min_selections: 1,
      max_selections: 5
    )

    [
      { key: "standard_item", name: "Standard Item", description: "Standard SKU fulfillment and shipping", price_cents: 4_500, metadata: { "sla_days" => 5 }, position: 1 },
      { key: "express_fulfillment", name: "Express Fulfillment", description: "Priority SKU pick, pack, and express dispatch", price_cents: 8_500, metadata: { "sla_days" => 2 }, position: 2 }
    ].each do |variant|
      bootstrap_offer_variant!(offer: offer, offer_item_type: item_type, **variant)
    end
  end

  def bootstrap_offer!(key:, name:, description:, vertical_key:, input_schema:)
    offer = offer_model.find_or_initialize_by(key: key)
    offer.name = name
    offer.description = description
    offer.vertical_key = vertical_key
    offer.input_schema = input_schema
    offer.active = true
    offer.save!
    offer
  end

  def bootstrap_offer_item_type!(key:, name:, description:)
    item_type = offer_item_type_model.find_or_initialize_by(key: key)
    item_type.name = name
    item_type.description = description
    item_type.input_kind = "selection"
    item_type.active = true
    item_type.save!
    item_type
  end

  def bootstrap_offer_item_type_assignment!(offer:, offer_item_type:, required:, position:, min_selections:, max_selections:)
    assignment = offer_item_type_assignment_model.find_or_initialize_by(offer_id: offer.id, offer_item_type_id: offer_item_type.id)
    assignment.required = required
    assignment.position = position
    assignment.min_selections = min_selections
    assignment.max_selections = max_selections
    assignment.save!
  end

  def bootstrap_offer_variant!(offer:, offer_item_type:, key:, name:, description:, price_cents:, metadata:, position:)
    variant = offer_variant_model.find_or_initialize_by(offer_id: offer.id, key: key)
    variant.offer_item_type_id = offer_item_type.id
    variant.name = name
    variant.description = description
    variant.price_cents = price_cents
    variant.metadata = metadata
    variant.active = true
    variant.position = position
    variant.save!
  end

  def offer_model
    bootstrap_model("offers")
  end

  def offer_item_type_model
    bootstrap_model("offer_item_types")
  end

  def offer_item_type_assignment_model
    bootstrap_model("offer_item_type_assignments")
  end

  def offer_variant_model
    bootstrap_model("offer_variants")
  end

  def bootstrap_model(table_name)
    @bootstrap_models ||= {}
    @bootstrap_models[table_name] ||= Class.new(ActiveRecord::Base) { self.table_name = table_name }
  end
end
