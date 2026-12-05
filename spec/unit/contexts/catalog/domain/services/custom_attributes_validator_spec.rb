require "rails_helper"

RSpec.describe Catalog::Domain::Services::CustomAttributesValidator do
  let(:schema) do
    [
      { "key" => "sku", "label" => "Product SKU", "type" => "text", "required" => true },
      { "key" => "product_url", "label" => "Reference URL", "type" => "url", "required" => false },
      { "key" => "weight", "label" => "Weight", "type" => "number", "required" => false }
    ]
  end

  it "succeeds when required fields and formats are valid" do
    result = described_class.validate(
      attributes: { "sku" => "SHOE-42", "product_url" => "https://example.com/item", "weight" => "1.5" },
      schema: schema,
      strict: true
    )

    expect(result).to be_success
  end

  it "fails when required field is missing in strict mode" do
    result = described_class.validate(attributes: {}, schema: schema, strict: true)

    expect(result).to be_failure
    expect(result.code).to eq(:invalid_custom_attributes)
    expect(result.data[:errors]).to include("Product SKU can't be blank")
  end

  it "allows missing required fields in non-strict draft mode while still validating formats" do
    draft_ok = described_class.validate(attributes: {}, schema: schema, strict: false)
    expect(draft_ok).to be_success

    bad_url = described_class.validate(attributes: { "product_url" => "not-a-url" }, schema: schema, strict: false)
    expect(bad_url).to be_failure
    expect(bad_url.data[:errors]).to include("Reference URL must be a valid http(s) URL")
  end
end
