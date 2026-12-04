# frozen_string_literal: true

module Parsers
  module Verticals
    module MediaEditing
      class UrlMetadataParser
        def self.extract(url)
          return {} if url.blank?

          Parsers::RawFootageUrlParser.metadata(url) || {}
        end
      end
    end
  end
end
