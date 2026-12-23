class GainsController < ApplicationController
  def index
    # ponytail: replays every security's history on each request. Cache or store gains if that gets slow.
    sales = Security.order(:symbol).flat_map do |security|
      security.acb_calculator.realized_gains.map { |gain| [security.symbol, gain] }
    end

    # Tax year is the calendar year of the trade date, newest year first.
    @sales_by_year = sales.
      sort_by { |_symbol, gain| gain.trade_date }.
      group_by { |_symbol, gain| gain.trade_date.year }.
      sort.reverse
  end
end
