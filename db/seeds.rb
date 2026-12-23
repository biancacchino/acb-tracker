# Loads a made-up sample portfolio so a fresh deploy has something to show.
# The trades are invented for the demo, not anyone's real history.
# Runs once, when `bin/rails db:prepare` creates the database, or by hand with `bin/rails db:seed`.
if Transaction.exists?
  Rails.logger.info "Skipping sample portfolio: transactions already exist."
else
  result = TransactionImporter.new(Rails.root.join("db/seeds/sample_transactions.csv").read).call
  raise "Sample portfolio didn't import: #{result.errors.join("; ")}" unless result.success?

  Rails.logger.info "Imported #{result.imported_count} sample transactions."
end
