require "rails_helper"

RSpec.describe Parsers::Verticals::MediaEditing::UrlMetadataParser do
  describe ".extract" do
    it "extracts metadata for recognized media urls" do
      metadata = described_class.extract("https://www.youtube.com/watch?v=dQw4w9WgXcQ")

      expect(metadata).to include("provider" => "youtube", "video_id" => "dQw4w9WgXcQ")
    end

    it "returns an empty hash for blank or unrecognized urls" do
      expect(described_class.extract("")).to eq({})
      expect(described_class.extract("https://example.com/raw.mov")).to eq({})
    end
  end
end
