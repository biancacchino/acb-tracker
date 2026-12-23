module Types
  class QueryType < GraphQL::Schema::Object
    field :securities, [SecurityType], null: false
    field :holdings, [HoldingType], null: false, description: "Securities still held, with their ACB."
    field :tax_years, [TaxYearType], null: false, description: "Realized gains by tax year, newest first."

    def securities
      Security.order(:symbol)
    end

    def holdings
      Portfolio.new.holdings
    end

    def tax_years
      Portfolio.new.tax_years
    end
  end
end
