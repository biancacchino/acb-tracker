# Architecture

Last checked against the code: 2026-12-23 at bd7495b
Update this file in the same change as any new page, module, data source, or outside service.

## Context

```mermaid
flowchart LR
  investor["Investor<br/><small>[person]</small><br/>tracks Canadian stock trades for taxes"]
  app["ACB Tracker<br/><small>[system: Rails 8.1]</small><br/>works out ACB and capital gains"]
  broker["Brokerage<br/><small>[outside system]</small><br/>source of trade history"]

  investor -- "uploads CSV, views pages, queries GraphQL (HTTPS)" --> app
  broker -. "investor exports trades as CSV" .-> investor

  classDef person fill:#08427b,color:#fff,stroke:#052e56
  classDef system fill:#1168bd,color:#fff,stroke:#0b4884
  classDef outside fill:#999999,color:#fff,stroke:#6b6b6b
  class investor person
  class app system
  class broker outside
```

## Containers

```mermaid
flowchart LR
  investor["Investor<br/><small>[person]</small>"]
  web["Web app<br/><small>[container: Rails 8.1, Puma on Render]</small><br/>HTML pages, CSV upload, GraphQL API"]
  db[("Database<br/><small>[container: Render Postgres]</small><br/>securities and transactions")]
  ci["CI<br/><small>[container: GitHub Actions]</small><br/>Brakeman, bundler-audit, RuboCop, RSpec"]

  investor -- "HTTPS" --> web
  web -- "Active Record (SQL)" --> db
  ci -- "runs on every PR and push to main" --> web

  classDef person fill:#08427b,color:#fff,stroke:#052e56
  classDef container fill:#1168bd,color:#fff,stroke:#0b4884
  class investor person
  class web,db,ci container
```

## Components inside the web app

```mermaid
flowchart TB
  investor["Investor"]

  subgraph web["Web app"]
    imports["ImportsController<br/><small>[component: controller]</small><br/>GET/POST /import"]
    holdings["HoldingsController<br/><small>[component: controller]</small><br/>GET / and /holdings"]
    gains["GainsController<br/><small>[component: controller]</small><br/>GET /gains"]
    graphql["GraphqlController + AcbTrackerSchema<br/><small>[component: GraphQL API]</small><br/>POST /graphql, read-only"]
    portfolio["Portfolio<br/><small>[component: plain Ruby]</small><br/>holdings and gains by tax year"]
    importer["TransactionImporter<br/><small>[component: service]</small><br/>parses and checks the CSV"]
    security["Security<br/><small>[component: model]</small><br/>one ticker symbol"]
    transaction["Transaction<br/><small>[component: model]</small><br/>buy, sell or split"]
    calculator["AcbCalculator<br/><small>[component: plain Ruby]</small><br/>replays trades into ACB and gains"]
  end

  db[("PostgreSQL")]

  investor -- "uploads CSV" --> imports
  investor -- "views" --> holdings
  investor -- "views" --> gains
  investor -- "queries" --> graphql
  imports -- "TransactionImporter.new(csv).call" --> importer
  importer -- "save! inside one DB transaction" --> transaction
  importer -- "find_or_initialize_by(symbol)" --> security
  importer -- "acb_calculator (oversell check)" --> security
  holdings -- "Portfolio.new.holdings" --> portfolio
  gains -- "Portfolio.new.tax_years" --> portfolio
  graphql -- "holdings, tax_years" --> portfolio
  graphql -- "securities" --> security
  portfolio -- "acb_calculator" --> security
  security -- "AcbCalculator.new(transactions in trade order)" --> calculator
  security -- "has_many" --> transaction
  security -- "SQL" --> db
  transaction -- "SQL" --> db

  classDef person fill:#08427b,color:#fff,stroke:#052e56
  classDef component fill:#85bbf0,color:#000,stroke:#5d8fbf
  class investor person
  class imports,holdings,gains,graphql,portfolio,importer,security,transaction,calculator component
```

| Component | Main rule it owns | File | Test |
|---|---|---|---|
| AcbCalculator | Buys add to ACB, sells take a share of it, splits change quantity only, overselling raises an error | `app/models/acb_calculator.rb` | `spec/models/acb_calculator_spec.rb` |
| TransactionImporter | One bad row rejects the whole file | `app/models/transaction_importer.rb` | `spec/models/transaction_importer_spec.rb` |
| Transaction | Trades need quantity and price, splits need a ratio, never both | `app/models/transaction.rb` | `spec/models/transaction_spec.rb` |
| Security | Symbols are unique, trimmed and upper case | `app/models/security.rb` | `spec/models/security_spec.rb` |
| Portfolio | Hides securities with zero shares, groups sales by the calendar year of the trade date | `app/models/portfolio.rb` | `spec/requests/holdings_spec.rb`, `spec/requests/gains_spec.rb` |
| ImportsController | Rejects missing files and files over 1 MB, asks for `UPLOAD_PASSWORD` when set | `app/controllers/imports_controller.rb` | `spec/requests/imports_spec.rb` |
| HoldingsController | Shows `Portfolio#holdings` | `app/controllers/holdings_controller.rb` | `spec/requests/holdings_spec.rb` |
| GainsController | Shows `Portfolio#tax_years` | `app/controllers/gains_controller.rb` | `spec/requests/gains_spec.rb` |
| AcbTrackerSchema | No mutations, money as `Decimal` strings | `app/graphql/` | `spec/requests/graphql_spec.rb` |
