# Computes holdings, adjusted cost base (ACB) and realized gains for one security.
# All amounts stay BigDecimal at full precision. Rounding to cents is a display concern.
class AcbCalculator
  class InsufficientSharesError < StandardError; end

  RealizedGain = Data.define(:trade_date, :quantity, :proceeds, :commission, :acb, :gain)

  attr_reader :quantity, :total_acb, :realized_gains

  # ponytail: expects one security's transactions in trade order (e.g. `.order(:trade_date, :id)`).
  # Same-day buys and sells are applied in the order given.
  def initialize(transactions)
    @quantity = BigDecimal(0)
    @total_acb = BigDecimal(0)
    @realized_gains = []
    transactions.each { |transaction| apply(transaction) }
  end

  def acb_per_share
    quantity.zero? ? BigDecimal(0) : total_acb / quantity
  end

  private

  def apply(transaction)
    case transaction.kind
    when "buy" then apply_buy(transaction)
    when "sell" then apply_sell(transaction)
    # Multiply before dividing so a 1-for-3 split of 300 shares gives exactly 100.
    when "split" then @quantity = quantity * transaction.split_to / transaction.split_from
    else raise ArgumentError, "unknown transaction kind: #{transaction.kind.inspect}"
    end
  end

  def apply_buy(transaction)
    @quantity += transaction.quantity
    @total_acb += transaction.quantity * transaction.price_per_share + transaction.commission
  end

  def apply_sell(transaction)
    if transaction.quantity > quantity
      raise InsufficientSharesError,
        "tried to sell #{transaction.quantity.to_s("F")} shares on #{transaction.trade_date}, " \
        "but only #{quantity.to_s("F")} are held"
    end

    # Multiply before dividing so the sold ACB keeps as much precision as possible.
    acb_sold = total_acb * transaction.quantity / quantity
    proceeds = transaction.quantity * transaction.price_per_share
    @realized_gains << RealizedGain.new(
      trade_date: transaction.trade_date,
      quantity: transaction.quantity,
      proceeds:,
      commission: transaction.commission,
      acb: acb_sold,
      gain: proceeds - transaction.commission - acb_sold,
    )

    @quantity -= transaction.quantity
    # Selling everything resets ACB exactly, so no division leftovers carry into the next buy.
    @total_acb = quantity.zero? ? BigDecimal(0) : total_acb - acb_sold
  end
end
