class HoldingsController < ApplicationController
  def index
    @holdings = Portfolio.new.holdings
  end
end
