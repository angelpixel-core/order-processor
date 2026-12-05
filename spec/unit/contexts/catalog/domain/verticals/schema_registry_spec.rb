require "rails_helper"

RSpec.describe Catalog::Domain::Verticals::SchemaRegistry do
  describe ".schema_for" do
    it "returns built-in presets for media_editing, ecommerce, and generic" do
      media_keys = described_class.schema_for(vertical_key: "media_editing").map { |f| f["key"] }
      ecom_keys = described_class.schema_for(vertical_key: "ecommerce").map { |f| f["key"] }
      generic_keys = described_class.schema_for(vertical_key: "unknown_vertical").map { |f| f["key"] }

      expect(media_keys).to eq(%w[source_url editing_instructions])
      expect(ecom_keys).to eq(%w[sku product_url notes])
      expect(generic_keys).to eq(%w[notes])
    end

    it "prefers offer.input_schema when present" do
      offer = Struct.new(:vertical_key, :input_schema).new(
        "ecommerce",
        [ { "key" => "custom_code", "label" => "Code", "type" => "text", "required" => true } ]
      )

      schema = described_class.schema_for(vertical_key: "ecommerce", offer: offer)
      expect(schema.map { |f| f["key"] }).to eq([ "custom_code" ])
    end
  end
end
