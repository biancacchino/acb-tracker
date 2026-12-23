# ACB Tracker

This project is a Rails app that works out the adjusted cost base (ACB) and capital gains of Canadian stock trades, from a CSV of buys, sells and splits.
The Canada Revenue Agency (CRA) taxes a sale on the gain over your ACB, and brokerages don't track ACB across accounts, so you have to work it out yourself.

**Live demo:** <https://acb-tracker.onrender.com>, loaded with a made-up sample portfolio.
The free Render plan sleeps after 15 minutes idle, so the first page can take about a minute to load.

![Capital gains page for the sample portfolio, grouped into tax years 2025 and 2024](docs/screenshot-gains.png)

## What it does

- **Import trades:** upload a CSV at `/import/new`.
  One bad row rejects the whole file, because a half-imported history gives the wrong ACB.
  On the live site, importing needs a password, so strangers can't change the demo data.
- **Holdings:** see each security's share count, total ACB and ACB per share at `/holdings`.
- **Capital gains:** see every sale grouped by tax year, with proceeds, ACB, commission and gain, at `/gains`.
- **GraphQL API:** read securities, holdings and gains by tax year at `POST /graphql`.

```mermaid
flowchart LR
  csv["Your trades<br/>(CSV file)"] --> import["/import/new<br/>checks every row"]
  import -- "all rows valid" --> db[("PostgreSQL")]
  import -. "any row bad: nothing saved,<br/>errors shown by line" .-> csv
  db --> calc["AcbCalculator<br/>replays trades in date order"]
  calc --> holdings["/holdings<br/>shares and ACB"]
  calc --> gains["/gains<br/>gains by tax year"]
  calc --> graphql["POST /graphql<br/>same numbers as JSON"]
```

## How ACB is calculated

`AcbCalculator` replays one security's trades in date order:

| Trade | Shares | Total ACB | Gain |
|---|---|---|---|
| Buy | go up | goes up by `quantity × price + commission` | none |
| Sell | go down | goes down by the sold share of ACB: `total ACB × sold ÷ held` | `proceeds − commission − ACB sold` |
| Split | multiplied by `split_to ÷ split_from` | stays the same | none |

Selling more shares than you hold is an error, and the import is rejected.

Here is an example with the sample file `spec/fixtures/files/transactions.csv`:

1. Buy 100 VFV at $100.00 with a $9.99 commission. Total ACB is $10,009.99.
2. Sell 40 VFV at $110.00 with a $9.99 commission. The ACB sold is $10,009.99 × 40 ÷ 100 = $4,003.996.
   The gain is $4,400.00 − $9.99 − $4,003.996 = $386.014, shown as $386.01.
3. 60 shares are left, with a total ACB of $6,005.994.
4. A 2-for-1 split turns them into 120 shares. The total ACB stays $6,005.994.

## Money handling

- Money is `BigDecimal` in Ruby and `decimal` in Postgres.
- ACB is kept at full precision.
  Amounts are rounded to the cent, half up, only when a page shows them.
- I don't use floats, because `0.1 + 0.2 != 0.3` in binary floating point, and small errors add up across many trades.
- The GraphQL API sends amounts as strings, like `"6005.994"`, because GraphQL's `Float` type is binary floating point too.

## GraphQL API

The API is read-only: it has no mutations.

```sh
curl -s https://acb-tracker.onrender.com/graphql \
  -H 'Content-Type: application/json' \
  -d '{"query":"{ holdings { symbol quantity totalAcb acbPerShare } taxYears { year totalGain } }"}'
```

| Query | Returns |
|---|---|
| `securities` | Each symbol with its transactions in trade order |
| `holdings` | Securities still held, with quantity, total ACB and ACB per share |
| `taxYears` | Each year's total gain and its sales, newest year first |

## CSV format

```csv
symbol,kind,trade_date,quantity,price_per_share,commission,split_from,split_to
VFV,buy,2025-01-10,100,100.00,9.99,,
VFV,sell,2025-03-15,40,110.00,9.99,,
VFV,split,2025-06-01,,,,1,2
```

- `kind` is `buy`, `sell` or `split`.
- `trade_date` is `YYYY-MM-DD`.
  Other formats like `01/02/2025` are rejected, because they are ambiguous.
- Buys and sells need `quantity` and `price_per_share`, and leave the split columns blank.
- Splits need `split_from` and `split_to` (a 2-for-1 split, where each share becomes two, is `1,2`), and leave quantity and price blank.
- A blank `commission` means 0.
- Files must be UTF-8 and under 1 MB.

## Run it locally

You need Ruby 3.4 and PostgreSQL 17.

```sh
bin/setup          # installs gems, creates the database, starts the server
bin/dev            # starts the server again later
```

Then open <http://localhost:3000> and upload `spec/fixtures/files/transactions.csv` at `/import/new`.
Locally, the import form has no password unless you set `UPLOAD_PASSWORD`.
To load the sample portfolio from the live demo instead, run `bin/rails db:seed`.

## Deploy

`render.yaml` is a Render blueprint for one web service and one Postgres database, both on the free plan.
Render redeploys on every push to `main`.

1. In Render, choose **New** > **Blueprint** and connect the repo.
2. Set `UPLOAD_PASSWORD` when Render asks. Production won't start without it.
3. Sign in to `/import/new` as `admin` with that password.

The first start creates the database and loads the sample portfolio.
The free database expires after 30 days.

## Tests and checks

```sh
bundle exec rspec     # model and request specs
bundle exec rubocop   # style
```

GitHub Actions runs Brakeman, bundler-audit, importmap audit, RuboCop and RSpec on every pull request and every push to `main`.

I use Wealthsimple's `ws-style` RuboCop config and `strong_migrations`.

## How the code fits together

The diagrams in [docs/architecture.md](docs/architecture.md) show the system, its containers and the components inside the Rails app.
The main files are:

- `app/models/acb_calculator.rb`: the ACB and gains math, in plain Ruby with no database calls.
- `app/models/transaction_importer.rb`: CSV parsing and checks, inside one database transaction.
- `app/models/portfolio.rb`: holdings and gains by tax year across every security, for the pages and the API.
- `app/graphql/`: the read-only GraphQL schema.
- `app/models/transaction.rb` and `app/models/security.rb`: validations that match the database check constraints.
- `app/controllers/`: one controller per page.

## Project status

CSV import, holdings, capital gains by tax year, the GraphQL API and the Render deploy are all on `main`.
CI runs security scans, RuboCop and RSpec on every pull request.

## Known gaps

- Uploading the same file twice imports every trade twice.
- Gains are grouped by the calendar year of the trade date.
  The CRA counts a sale in the year it settles (one business day later since May 2024), so a sale on December 31 can belong to the next tax year.
- The superficial loss rule isn't handled yet.

This app isn't tax advice.
Check the numbers against your own records before you file.
