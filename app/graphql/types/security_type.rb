module Types
  class SecurityType < GraphQL::Schema::Object
    field :symbol, String, null: false
    field :transactions, [TransactionType], null: false, description: "In trade order, the order ACB is calculated in."

    def transactions
      object.transactions.order(:trade_date, :id)
    end
  end
end
