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
- [ ] Model validations so bad CSV rows get readable errors (the DB constraints already exist)
- [ ] CSV upload form and an import class (stdlib `CSV`), test-first
- [ ] Decide on a CSV format and add a sample file to `spec/fixtures`
- [ ] Reverse splits: a split's `quantity` is stored as one ratio, so 1-for-3 becomes 0.33333333 and leaves 300 shares at 99.999999.
  Consider `split_from`/`split_to` columns before importing real data.
- [ ] Reject the whole file if any row is invalid (wrap the import in a DB transaction)
- [ ] Run `AcbCalculator` per security on the transactions, ordered by trade date
- [ ] Holdings page: quantity, total ACB and ACB per share for each security

## Days 6-7: capital gains report page
- [ ] Group realized gains by tax year (the calendar year of the trade date)
- [ ] Report page with each year's total and each sale's proceeds, ACB, commission and gain
- [ ] Round to cents only for display (see Money handling below)
- [ ] Request specs for the upload and report pages

## Day 8: GraphQL
- [ ] Add `graphql-ruby` with a small read-only schema: securities, holdings, gains by year
- [ ] Return money as strings, not floats (GraphQL `Float` would lose precision)

## Days 9-10: deploy and README
- [ ] Deploy to Render or Fly.io with a managed Postgres
- [ ] Add an RSpec job to the GitHub Actions CI (needs a Postgres service)
- [ ] README: what it does, how to run it, a screenshot, the live link
- [ ] README "Money handling" section:
  - Money is `BigDecimal` in Ruby and `decimal` in Postgres
  - Rounding rules: ACB is kept at full precision, and rounding happens only when amounts are shown (to the cent, half-up)
  - Why not floats: `0.1 + 0.2 != 0.3` in binary floating point, and small errors add up across many trades
- [ ] README line: "I use Wealthsimple's `ws-style` RuboCop config and `strong_migrations`."

## Stretch (not now)
- [ ] Superficial loss rule

## Notes
- **Encrypt personal data:** when a model stores personal data (for example an `Account` with an account name or number), use Rails' built-in `encrypts` on those columns.
  Run `bin/rails db:encryption:init` and keep the keys in Rails credentials.
