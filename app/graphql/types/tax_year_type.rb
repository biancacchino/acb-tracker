module Types
  class TaxYearType < GraphQL::Schema::Object
    field :year, Integer, null: false, description: "Calendar year of the trade date."
    field :total_gain, DecimalType, null: false
    field :sales, [SaleType], null: false
  end
end
