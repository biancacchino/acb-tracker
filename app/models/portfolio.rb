# Holdings and realized gains across every security. The HTML pages and the GraphQL API both read from here.
class Portfolio
  Holding = Data.define(:symbol, :quantity, :total_acb, :acb_per_share)
  Sale = Data.define(:symbol, :trade_date, :quantity, :proceeds, :commission, :acb, :gain)
  TaxYear = Data.define(:year, :sales) do
    def total_gain = sales.sum(&:gain)
  end

  def initialize
    # ponytail: replays every security's full history per request. Cache or store results if that gets slow.
    @calculators = Security.order(:symbol).map { |security| [security.symbol, security.acb_calculator] }
  end

  # Securities still held. Fully sold ones are left out.
  def holdings
    @calculators.filter_map do |symbol, calculator|
      next if calculator.quantity.zero?

      Holding.new(symbol:, quantity: calculator.quantity, total_acb: calculator.total_acb,
        acb_per_share: calculator.acb_per_share)
    end
  end

  # Tax year is the calendar year of the trade date. Newest year first, sales in date order within a year.
  def tax_years
    sales = @calculators.flat_map do |symbol, calculator|
      calculator.realized_gains.map { |gain| Sale.new(symbol:, **gain.to_h) }
    end

    sales.sort_by(&:trade_date).
      group_by { |sale| sale.trade_date.year }.
      map { |year, sales_in_year| TaxYear.new(year:, sales: sales_in_year) }.
      sort_by(&:year).reverse
  end
end
