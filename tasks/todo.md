# ACB tracker: 10-day plan

Goal: a portfolio project for the Wealthsimple Summer 2027 SWE internship (posting opens Jan 4, 2027).
Done for each step means `bundle exec rspec` and `bundle exec rubocop` both pass.

## Session 1: scaffold (Dec 23)
- [x] Install Ruby 3.4 (mise), Rails 8.1, Postgres 17
- [x] `rails new` with Postgres, no minitest, then add RSpec
- [x] RuboCop with `ws-style` (Wealthsimple's config)
- [x] `strong_migrations`, with the existing migrations passing it
- [x] `Security` and `Transaction` models, with DB constraints for required fields and positive quantity
- [x] `AcbCalculator` written test-first: buy with commission, multiple buys, partial sell, sell all, split, oversell error
- [x] Encryption check: no model stores personal data yet, so nothing uses `encrypts` (see the note below)

## Days 1-2: learn Ruby basics
- [ ] Read through the code from session 1 and look up anything unfamiliar
- [ ] Ruby basics: blocks, `each`/`map`/`reduce`, symbols, hashes, `attr_reader`, modules
- [ ] Rails basics: migrations, Active Record, associations, validations, enums
- [ ] Do a few Exercism Ruby exercises to practise

## Days 3-5: models, CSV import, ACB calculation
CSV header: `symbol,kind,trade_date,quantity,price_per_share,commission,split_from,split_to`.
Dates are YYYY-MM-DD, a blank commission means 0, and one bad row rejects the whole file.
- [x] Migrations: add `split_from`/`split_to`, make `quantity` nullable for splits, add check constraints, then validate them in a second migration.
  Verify: `bin/rails db:migrate` passes strong_migrations, and the DB constraint specs pass.
- [x] `AcbCalculator` uses `split_from`/`split_to`.
  Verify: a spec shows a 1-for-3 split turns 300 shares into exactly 100.
- [x] Model validations on `Security` and `Transaction`.
  Verify: model specs show a readable message for each bad field.
- [x] `TransactionImporter` (stdlib `CSV`, one DB transaction), test-first, with fixtures in `spec/fixtures/files`.
  Verify: importer spec covers valid rows, bad headers, bad dates, bad numbers, oversells, and rollback.
- [x] Upload form at `/import/new`.
  Verify: imports request spec, plus a manual upload in `bin/dev`.
- [x] Holdings page (quantity, total ACB, ACB per share) using `AcbCalculator` with `.order(:trade_date, :id)`.
  Verify: holdings request spec, plus a manual check against hand-computed numbers.
- [x] Done: `bundle exec rspec` and `bundle exec rubocop` both pass.
- Known gap: uploading the same file twice duplicates every transaction.

## Days 6-7: capital gains report page
- [x] Group realized gains by tax year (the calendar year of the trade date)
- [x] Report page with each year's total and each sale's proceeds, ACB, commission and gain
- [x] Round to cents only for display (see Money handling below)
- [x] Request specs for the report page

## Day 8: GraphQL
- [x] Add `graphql-ruby` with a small read-only schema: securities, holdings, gains by year
- [x] Return money as strings, not floats (GraphQL `Float` would lose precision)

## Days 9-10: deploy and README
- [x] Deploy to Render or Fly.io with a managed Postgres
  - [x] `render.yaml` blueprint, password on the import form (`UPLOAD_PASSWORD`), sample portfolio seed
  - [x] Connected the repo in Render. Live at https://acb-tracker.onrender.com
- [x] Add an RSpec job to the GitHub Actions CI (needs a Postgres service)
- [x] README: what it does, how to run it, a screenshot, the live link
- [x] README "Money handling" section:
  - Money is `BigDecimal` in Ruby and `decimal` in Postgres
  - Rounding rules: ACB is kept at full precision, and rounding happens only when amounts are shown (to the cent, half-up)
  - Why not floats: `0.1 + 0.2 != 0.3` in binary floating point, and small errors add up across many trades
- [x] README line: "I use Wealthsimple's `ws-style` RuboCop config and `strong_migrations`."

## Stretch (not now)
- [ ] Superficial loss rule

## Notes
- **Encrypt personal data:** when a model stores personal data (for example an `Account` with an account name or number), use Rails' built-in `encrypts` on those columns.
  Run `bin/rails db:encryption:init` and keep the keys in Rails credentials.
- **Tax year by trade date or settlement date:** the gains report groups sales by the calendar year of the trade date, as planned.
  The CRA counts a sale in the year it settles (T+1 since May 2024), so a sale on Dec 31 can belong to the next tax year.
  Decide whether to store a settlement date before relying on the report near year end.
