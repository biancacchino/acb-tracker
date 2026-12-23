class HoldingsController < ApplicationController
  def index
    # ponytail: one query per security. Preload transactions if the list gets long.
    @holdings = Security.order(:symbol).filter_map do |security|
      calculator = security.acb_calculator
      [security, calculator] unless calculator.quantity.zero?
    end
  end
end
