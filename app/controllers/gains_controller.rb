class GainsController < ApplicationController
  def index
    @tax_years = Portfolio.new.tax_years
  end
end
