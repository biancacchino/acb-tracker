module Types
  class SaleType < GraphQL::Schema::Object
    field :symbol, String, null: false
    field :trade_date, GraphQL::Types::ISO8601Date, null: false
    field :quantity, DecimalType, null: false
    field :proceeds, DecimalType, null: false
    field :acb, DecimalType, null: false, description: "ACB of the shares sold."
    field :commission, DecimalType, null: false
    field :gain, DecimalType, null: false, description: "Proceeds minus commission minus ACB. Negative for a loss."
  end
end
