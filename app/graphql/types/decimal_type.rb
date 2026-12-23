module Types
  # GraphQL's Float is binary floating point, so 0.1 + 0.2 would come back as 0.30000000000000004.
  # Sending a string keeps every digit of the BigDecimal. Clients round for display.
  class DecimalType < GraphQL::Schema::Scalar
    graphql_name "Decimal"
    description "A decimal number sent as a string so no digits are lost to floating point, for example \"6005.994\"."

    def self.coerce_result(value, _context)
      value.to_s("F")
    end
  end
end
