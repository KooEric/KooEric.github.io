---
layout: project
project: de-arsenal
lang: en
alt: /ko/projects/de-arsenal/
title: DE Arsenal
description: "Data pipelines you can kill, rerun, and check before they publish, including the SQL your AI just changed."
---

<figure class="gif">
  <img src="/assets/gifs/kill-rerun.gif" alt="pugio run killed with kill -9 halfway through 80 API pages, then the same command: 30 pages skipped, 50 written, 80,000 rows and 80,000 distinct ids.">
  <figcaption>A run killed with <code>kill -9</code> halfway through 80 API pages. The same command again skips the 30 finished pages: 80,000 rows, 80,000 distinct ids.</figcaption>
</figure>

DE Arsenal ingests files, APIs and databases into Parquet, transforms them with DuckDB, and shows what a new batch would change before it replaces anything. Pipelines are YAML files on one machine; there is no server to run.

## Try it in a minute

```bash
uv tool install de-arsenal          # or: pip install de-arsenal
arsenal init csv-cleanup            # a project with a sample CSV in input/
arsenal run                         # ingest, then transform
arsenal query "SELECT * FROM './data/clean/*.parquet' LIMIT 10"
```

To try it without installing, put `uvx --from de-arsenal` in front of each command.

## What it does

- **Kill it any time.** Each page, file or batch is recorded when its write finishes. Stop a run and start it again: finished units are skipped. In four crash-injected experiments on real data, reruns ended with 0 duplicate or missing rows.
- **See the change before it lands.** `arsenal dataset preview` counts the rows a new batch would add, remove and update, and `apply` publishes exactly what you saw or refuses.
- **Check what a SQL change did.** `libra diff` runs the old and new SQL inside your warehouse (DuckDB, Databricks, Snowflake, Redshift, Trino) and brings back only aggregate differences: row counts, duplicate keys, changed values.
- **Grade the agent.** Augur turns questions into SQL, sends model calls through an AI gateway when you set one, and `augur scorecard` grades a run on accuracy, safety, cost and reliability.

## Describe it to an agent

<figure class="gif">
  <img src="/assets/gifs/agent-excel-merge-en.gif" alt="Claude Code with the de-arsenal plugin, asked to merge three employee CSVs and drop duplicate ids: it profiles the files, writes UTF-8 copies, previews and publishes, and reports 480 rows to 400 with leading zeros kept.">
  <figcaption>"Combine these files and remove the duplicates." The agent profiles the files, previews the result and reports in row counts.</figcaption>
</figure>

```text
/plugin marketplace add KooEric/de-arsenal
/plugin install de-arsenal@de-arsenal
```

The skills write ordinary YAML specs that you can read and edit, and `arsenal check` validates them without running anything. Codex, Cursor and ChatGPT uploads are covered in the [README](https://github.com/KooEric/de-arsenal#describe-it-to-an-agent).

## The tools inside

Each tool also installs and runs on its own; they exchange data only as Parquet files.

| Tool | Does |
|---|---|
| **Arsenal** | Project CLI: `init`, `run`, `status`, `query`, `dataset` review and publish |
| **Pugio** | Ingestion from REST, files and databases into Parquet, DuckDB, Postgres, S3 and Redshift |
| **Gladius** | YAML transforms compiled to DuckDB SQL, incremental runs |
| **Libra** | Diffs the result of a SQL change inside the warehouse |
| **Augur** | Questions to SQL with an eval harness and `augur scorecard` |
| **Censor** | Grades a project from its files and run state, with evidence |
| **Vigil** | Detection rules over security logs, with ATT&CK coverage |

Plus Onager, Scutum, Scorpio, Spatha, Hasta, Ballista, Aquila and Pilum: 16 packages on PyPI in all. The full table is in the [README](https://github.com/KooEric/de-arsenal#tools).
