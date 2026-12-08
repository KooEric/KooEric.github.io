---
layout: project
project: fons
lang: en
alt: /ko/projects/fons/
title: fons
description: "Query anything, from one binary. Register a source once and query or join it in one line of SQL; hand it to an AI agent read-only over MCP."
---

<figure class="gif">
  <img src="/assets/gifs/fons-query.gif" width="900" height="540" alt="Terminal: fons add registers users.csv and orders.csv, one fons sql joins them into orders and revenue per plan, and a second query shows the email column masked as three dots.">
  <figcaption>Two CSV files registered and joined in one query. The email column comes back masked unless you pass <code>--no-mask</code>. Recorded with fons 0.2.0.</figcaption>
</figure>

fons registers a data source once and lets you query it, and join it with any other source, in one line of SQL. It is a single Go binary with DuckDB inside. There is no server and no daemon: each command starts, answers and exits.

## Why it exists

- **One door for agents.** `fons mcp` gives an AI agent five read-only tools (`list_sources`, `list_tables`, `describe`, `peek`, `query`). Only a single `SELECT` runs, sensitive columns are masked and results are capped. The agent never sees a password.
- **Small.** `fons ls` peaks at 30 MB of memory and `fons sql "select 42"` at 64 MB. CI fails if either passes its budget.
- **Bounded.** Every query runs under a memory limit, 1 GB by default. Past it DuckDB spills to disk instead of taking the machine.
- **Only what you name.** A query opens connections only to the sources it mentions. Passwords stay in the environment as `${VAR}`.
- **A record of what was read.** A per-source `policy` (allow, deny, mask, row limits) applies to the CLI and to agents, and `fons log` shows what was read, by which client, and what was refused.

## Install

```bash
brew tap KooEric/fons https://github.com/KooEric/fons
brew install KooEric/fons/fons
# or
curl -fsSL https://raw.githubusercontent.com/KooEric/fons/main/install.sh | sh
```

Linux and macOS, amd64 and arm64. The install script checks the SHA-256.

## Give it to an agent

```bash
claude mcp add fons -- fons mcp
```

Or install the Claude Code plugin, which adds the server and a short skill on how to use it:

```text
/plugin install fons --marketplace KooEric/fons
```

Setup for Claude Desktop, Cursor and others is in [docs/mcp.md](https://github.com/KooEric/fons/blob/main/docs/mcp.md).

## Sources

| Location | Kind |
|---|---|
| `./data/*.csv`, `.json`, `.parquet`, `.xlsx`, `s3://`, `https://` | files |
| `postgres://`, `mysql://`, `./app.sqlite`, `./local.duckdb` | read through DuckDB |
| `redshift://`, `trino://` (Hive, Iceberg, Delta), `presto://` | runs on the engine |
| `snowflake://`, `spark://` | runs on the engine, through a plugin |

`fons add` also takes what you would copy from DBeaver or DataGrip, such as a JDBC URL, and says what it changed. Remote engines run the query themselves inside a read-only transaction, so a billion-row table never comes to your laptop.

## Works with

DE Arsenal reads the same `sources.yaml`, so a pipeline or a Libra diff can use a source you registered once. arche maps the SQL tables in a repository to fons sources with `arche.py REPO --fons`.
