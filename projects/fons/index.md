---
layout: project
project: fons
lang: en
alt: /ko/projects/fons/
title: "fons: query any data source with SQL, read-only MCP for agents"
image: /assets/meerkatia/fons.webp
description: "fons registers a data source once so you can query or join it in a single SQL statement, and gives AI agents read-only access over MCP."
canonical_url: https://meerkatia.github.io/projects/fons/
sitemap: false
---

<figure class="gif">
  <img src="/assets/terminal/fons-join.gif" width="1291" height="941" alt="Terminal: fons add registers users.csv and shop.sqlite, one fons sql joins them into orders and revenue per plan, and a second query shows the email column masked as three dots.">
  <figcaption>A CSV file and a SQLite database, joined in one query. fons masks the email column unless you pass <code>--no-mask</code>. Recorded with fons 0.8.0.</figcaption>
</figure>

fons registers a data source once. After that you can query it, or join it with any other registered source, in a single SQL statement. It is one Go binary with DuckDB built in. There is no server or daemon; each command starts, prints its result and exits.

## What it does

- `fons mcp` gives an AI agent five read-only tools: `list_sources`, `list_tables`, `describe`, `peek` and `query`. Only one `SELECT` runs per call, sensitive columns are masked, and results are capped. The agent does not see database passwords.
- It uses little memory. `fons ls` peaks at 30 MB and `fons sql "select 42"` at 64 MB, and CI fails if either goes over budget.
- Every query runs under a memory limit, 1 GB by default. Above the limit, DuckDB spills to disk.
- A query connects only to the sources it names. Passwords stay in environment variables, written as `${VAR}` in the config.
- You can give each source a `policy` that allows or denies tables, masks columns and limits rows. It applies to the CLI and to agents, and `fons log` shows what was read, by which client, and what was refused.

## Install

```bash
brew tap Meerkatia/fons https://github.com/Meerkatia/fons
brew install Meerkatia/fons/fons
# or
curl -fsSL https://raw.githubusercontent.com/Meerkatia/fons/main/install.sh | sh
```

Builds are available for Linux and macOS on amd64 and arm64. The install script checks the SHA-256 checksum.

## Use it from an agent

```bash
claude mcp add fons -- fons mcp
```

Or install the fons skill from the Meerkatia marketplace. Claude then runs read-only queries with the fons command line:

```text
/plugin marketplace add Meerkatia/skills
/plugin install fons@meerkatia
```

Setup for Claude Desktop, Cursor and other clients is in [docs/mcp.md](https://github.com/Meerkatia/fons/blob/main/docs/mcp.md).

## Token use

We measured whether an agent spends fewer tokens going through fons than reading the database itself. Claude Code (Sonnet) answered 10 analytics questions, three runs each, with either only a shell or only fons. Each answer was checked against a gold query.

| Setup | Access | Correct | Median input tokens | Median turns | Cost of 30 runs |
|---|---|---|---|---|---|
| Redshift (Postgres stand-in) | `psql` | 29/30 | 14,954 | 5 | $0.338 |
| Redshift (Postgres stand-in) | fons | 30/30 | 11,798 | 4 | $0.337 |
| Local SQLite file | `sqlite3` | 30/30 | 8,950 | 3 | $0.255 |
| Local SQLite file | fons | 30/30 | 6,396 | 2 | $0.278 |

fons used fewer input tokens and fewer turns in both setups. For a local source, fons lists the tables and columns in its instructions when the session starts, so the agent usually answered with a single query: 29% fewer input tokens than with `sqlite3`. On the warehouse, `psql` first looked for the tables in the wrong schema, while fons listed every table with its columns in one call: 21% fewer input tokens. Cost was the same on the warehouse and about 9% higher on the local file, because the schema sent at the start of each session is written to the prompt cache, which costs more than the cache reads it saves in a two-turn session. The questions, data, runner and raw runs are in [fons PR #18](https://github.com/Meerkatia/fons/pull/18) (`bench/tokens`).

### With arche

Some questions need the company's definitions: "net revenue" or "active customers", or "revenue" meaning delivered orders only. [arche](/projects/arche/) reads a repository's SQL and writes down, for each table the code builds, the tables it reads, its joins, the rows it keeps and its column expressions. `fons mcp --context` gives that summary to the agent at the start of the session. We asked 6 such questions, three runs each, on a made-up shop with four SQL models and on TPC-H data with 200 SQL models. The shell agent got a copy of the analytics code to read. Re-measured on 2026-12-16 with Claude Code 2.1.348, Sonnet 5.5 and arche 1.10.1:

| Access | Shop, 4 models | TPC-H, 200 models |
|---|---|---|
| `sqlite3` and the code | 18/18 · 12,543 tokens · $0.238 | 18/18 · 22,328 tokens · $0.305 |
| fons, no context | 0/18 · 8,868 tokens · $0.274 | 3/18 · 5,056 tokens · $0.139 |
| fons with arche's context | 18/18 · 6,366 tokens · $0.174 | 18/18 · 8,510 tokens · $0.152 |

Tokens are the median input per question; cost is for the 18 runs. Asked "How many active customers do we have?", fons alone answered 581, 2,592 and 4,260, because nothing told it the definition. With arche's context it answered 1,834 each time, the number the code's model returns. The context halved the input tokens on the small repository and cut them by 62% with 200 models, where it also cost half as much as the shell agent. Both repositories are small and clean, and every definition is in SQL. The demo and a recording are in [arche's examples](https://github.com/Meerkatia/arche/tree/main/docs/examples/with-fons).

In fons 0.5 and arche 1.9 I cut the fixed cost each session pays: shorter tool definitions, one line of context for a large repository, and definitions fetched when a question needs them. On public TPC-H data with 6, 40 and 200 models, fons + arche read 34 to 44% fewer input tokens per question than a shell agent with the code, cost 8 to 34% less, and answered every question correctly. The full table is in [part 2 of the benchmark post](/projects/fons/blog/ai-agent-accuracy-safety-tokens/).

### Checking a change with Libra

Libra, in [de-arsenal](/projects/de-arsenal/), runs the old and new version of a SQL model inside the warehouse and returns only counts and totals. It can read a fons source, and with arche runs of both commits it names the line that likely caused each difference, for example a filter whose condition changed. We gave the agent a repository whose last commit changes one model and asked what the change does to the result: row counts, or how much a total moves and how many rows change. There were five changes, including one refactor that changes nothing, and three runs each.

| Access | Correct | Median input tokens | Median turns | Cost of 15 runs |
|---|---|---|---|---|
| `sqlite3` and `git` | 15/15 | 12,714 | 4 | $0.179 |
| Libra on a fons source, with arche | 15/15 | 9,006 | 3 | $0.122 |

Both got every answer right. The shell agent read the diff and wrote its own before and after queries. The Libra agent made one `libra diff` call and reported its numbers, using 29% fewer input tokens and costing 32% less. It also never had direct access to the database: its shell could only run `libra`, `git` and `cat`. The changes were small and the data was a local file, so larger models and remote warehouses are not covered by these numbers. The measured Libra and arche are in [de-arsenal PR #130](https://github.com/Meerkatia/de-arsenal/pull/130) and [arche PR #52](https://github.com/Meerkatia/arche/pull/52), and the raw runs are in `bench/tokens` of fons PR #18.

## Sources

| Location | How fons reads it |
|---|---|
| `./data/*.csv`, `.json`, `.parquet`, `.xlsx`, `s3://`, `https://` | Files, read by DuckDB |
| `postgres://`, `mysql://`, `./app.sqlite`, `./local.duckdb` | Attached through DuckDB |
| `iceberg://` | Tables of an Iceberg REST catalog, such as Cloudflare R2 Data Catalog or Apache Polaris |
| `kafka://` | Topics, offsets and consumer lag of Kafka or Redpanda. fons never shows message contents |
| `redshift://`, `trino://` (Hive, Iceberg, Delta), `presto://` | The query runs on the engine |
| `snowflake://`, `spark://` (also Databricks) | The query runs on the engine, through a plugin |

`fons add` also accepts a JDBC URL copied from DBeaver or DataGrip and tells you how it saved it. Remote engines run the query in a read-only transaction and stream the result back, so large tables stay on the server.

### When is this data from?

An answer read from an Iceberg table names the snapshot it came from, when that snapshot was committed, and how long ago. `fons log --json` keeps it. To run the same query on the same data later, add `AT (VERSION => snapshot id)` after the table name.

## With DE Arsenal and arche

DE Arsenal reads the same `sources.yaml`, so its pipelines and Libra diffs can use a source you registered in fons. `arche.py REPO --fons` matches the SQL tables in a repository to fons sources.
