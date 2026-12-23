# Imports a CSV of trades. One bad row rejects the whole file, because a half-imported history gives wrong ACB.
class TransactionImporter
  HEADERS = %w[symbol kind trade_date quantity price_per_share commission split_from split_to].freeze
  ISO_DATE = /\A\d{4}-\d{2}-\d{2}\z/
  BYTE_ORDER_MARK = "﻿".freeze

  Result = Data.define(:imported_count, :errors) do
    def success? = errors.empty?
  end

  def initialize(csv_text)
    @csv_text = csv_text
  end

  def call
    # Uploads arrive as binary, so label the bytes as UTF-8 and check they really are.
    text = @csv_text.dup.force_encoding(Encoding::UTF_8)
    return failure("The file isn't valid UTF-8 text") unless text.valid_encoding?

    table = CSV.parse(text.delete_prefix(BYTE_ORDER_MARK), headers: true, strip: true)
    return failure("The file has no transactions") if table.empty?

    header_errors = check_headers(table.headers)
    return failure(*header_errors) if header_errors.any?

    import(table)
  rescue CSV::MalformedCSVError => error
    failure("The file isn't valid CSV: #{error.message}")
  end

  private

  def check_headers(headers)
    missing = HEADERS - headers
    unexpected = headers - HEADERS
    errors = []
    errors << "Missing columns: #{missing.join(", ")}" if missing.any?
    errors << "Unexpected columns: #{unexpected.compact.join(", ")}" if unexpected.any?
    errors
  end

  def import(table)
    errors = []
    securities = Set.new

    ApplicationRecord.transaction do
      # ponytail: line = row index + 2 (header is line 1). A quoted field with a newline inside throws this off.
      table.each.with_index(2) do |row, line|
        transaction, row_errors = build_transaction(row)
        if row_errors.empty?
          transaction.save!
          securities << transaction.security
        else
          errors.concat(row_errors.map { |message| "Line #{line}: #{message}" })
        end
      end

      # Only replay history when every row is valid: a skipped row would cause misleading oversell errors.
      errors.concat(oversell_errors(securities)) if errors.empty?
      raise ActiveRecord::Rollback if errors.any?
    end

    errors.any? ? failure(*errors) : Result.new(imported_count: table.size, errors: [])
  end

  def build_transaction(row)
    security = Security.find_or_initialize_by(symbol: row["symbol"])
    transaction = Transaction.new(
      security:,
      kind: row["kind"],
      trade_date: (row["trade_date"] if iso_date?(row["trade_date"])),
      quantity: row["quantity"].presence,
      price_per_share: row["price_per_share"].presence,
      commission: row["commission"].presence || "0",
      split_from: row["split_from"].presence,
      split_to: row["split_to"].presence,
    )

    security.validate if security.new_record?
    transaction.validate
    unless iso_date?(row["trade_date"])
      # Replace "can't be blank" with a message that says which format is expected.
      transaction.errors.delete(:trade_date)
      transaction.errors.add(:trade_date, "must be a real date in YYYY-MM-DD format")
    end

    [transaction, security.errors.full_messages + transaction.errors.full_messages]
  end

  # Rails would read "01/02/2025" as 1 February without complaint, so only exact ISO dates get through.
  def iso_date?(value)
    ISO_DATE.match?(value.to_s) && Date.iso8601(value)
  rescue Date::Error
    false
  end

  # Replays each touched security's full history, including earlier imports, so an oversell anywhere is caught.
  def oversell_errors(securities)
    securities.filter_map do |security|
      AcbCalculator.new(security.transactions.order(:trade_date, :id))
      nil
    rescue AcbCalculator::InsufficientSharesError => error
      "#{security.symbol}: #{error.message}"
    end
  end

  def failure(*errors)
    Result.new(imported_count: 0, errors:)
  end
end
