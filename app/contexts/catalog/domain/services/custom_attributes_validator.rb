# frozen_string_literal: true

require "uri"

module Catalog
  module Domain
    module Services
      class CustomAttributesValidator
        def self.validate(attributes:, schema:, strict: true)
          new(attributes:, schema:, strict:).validate
        end

        def initialize(attributes:, schema:, strict: true)
          @attributes = (attributes || {}).stringify_keys
          @schema = Array(schema).map(&:stringify_keys)
          @strict = strict
        end

        def validate
          errors = []

          schema.each do |field|
            key = field["key"].to_s
            label = field["label"].presence || key.humanize
            value = attributes[key]

            if strict && field["required"] && value.blank?
              errors << "#{label} can't be blank"
              next
            end

            next if value.blank?

            case field["type"].to_s
            when "url"
              errors << "#{label} must be a valid http(s) URL" unless valid_http_url?(value)
            when "number"
              errors << "#{label} must be a valid number" unless numeric_value?(value)
            end
          end

          return Core::Result::Success.(data: { attributes: attributes }) if errors.empty?

          Core::Result::Failure.(message: errors.join(", "), code: :invalid_custom_attributes, data: { errors: errors })
        end

        private

        attr_reader :attributes, :schema, :strict

        def valid_http_url?(value)
          uri = URI.parse(value.to_s.strip)
          uri.is_a?(URI::HTTP) && uri.host.present?
        rescue URI::InvalidURIError
          false
        end

        def numeric_value?(value)
          Float(value.to_s)
          true
        rescue ArgumentError, TypeError
          false
        end
      end
    end
  end
end
