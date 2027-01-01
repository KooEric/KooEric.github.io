---
layout: project
project: de-arsenal
lang: en
alt: /ko/projects/de-arsenal/
title: "DE Arsenal: resumable data pipelines and SQL result diffs"
image: /assets/meerkatia/de-arsenal.webp
description: "DE Arsenal runs data pipelines that resume after a crash and shows what a change would publish, including results of SQL an AI changed."
canonical_url: https://meerkatia.github.io/projects/de-arsenal/
sitemap: false
---

<figure class="gif">
  <img src="/assets/terminal/resume.gif" width="1450" height="786" alt="pugio run is killed while it loads 80 API pages, pugio status shows 28 pages done, then the same command skips those 28 and writes the other 52, and a query counts 80,000 rows and 80,000 distinct IDs.">
  <figcaption>DE Arsenal 1.10.1, killed with 28 of 80 API pages done. The same command finishes the other 52: 80,000 rows and 80,000 distinct IDs. After <code>kill -9</code> the next run waits up to a minute for the old lock to expire. That wait is cut.</figcaption>
</figure>

DE Arsenal loads files, APIs and databases into Parquet, transforms them with DuckDB, and shows what a new batch would change before it replaces the published data. Pipelines are YAML files on one machine, with no server to run.

## Try it

```bash
uv tool install de-arsenal          # or: pip install de-arsenal
arsenal init csv-cleanup            # a project with a sample CSV in input/
arsenal run                         # ingest, then transform
arsenal query "SELECT * FROM './data/clean/*.parquet' LIMIT 10"
```

To run it without installing, put `uvx --from de-arsenal` in front of each command.

## What it does

- It records each page, file or batch when its write finishes. If a run stops, running it again skips the finished parts. In four tests that crashed runs on real data, the reruns had no duplicate or missing rows.
- `arsenal dataset preview` counts the rows a new batch would add, remove and update. `arsenal dataset apply` publishes exactly what the preview showed, or refuses if the data changed after the preview.
- `libra diff` runs the old and new SQL inside your warehouse (DuckDB, Databricks, Snowflake, Redshift or Trino) and returns only aggregate differences: row counts, duplicate keys and how many values changed.
- `libra publish` builds a SQL model beside its table, compares the two, and replaces the table only if the result passes: no lost rows or columns, no column gone empty, no duplicate keys. It works on DuckDB and on Spark with Iceberg. On Spark with Iceberg it can also rebuild only the time windows that received new rows, and skip models whose inputs did not change.
- Hasta reads Kafka and Redpanda topics in microbatches and keeps the offsets in its own checkpoint, moved only after a batch is written. On a real Redpanda broker, 20,000 orders went through eight crashes while a producer kept writing, and each arrived exactly once. It can write each batch to Iceberg as one snapshot, and `hasta status` counts the records still waiting. Install it with `pip install "de-hasta[kafka]"`. [How it was tested](/projects/de-arsenal/blog/kafka-crash-exactly-once/)
- Ballista runs the same YAML transform on Spark on Kubernetes. The [local lab](https://github.com/Meerkatia/de-arsenal/blob/main/docs/local-lab.md) compares it with DuckDB on TPC-H data: at 59 million rows on one 4 vCPU machine, DuckDB took 10 seconds and Spark 105, with the same answer. [What the lab found](/projects/de-arsenal/blog/spark-on-kubernetes-same-answer/)
- Augur turns questions into SQL. If you configure an AI gateway, Augur sends its model calls through it, and `augur scorecard` scores each eval run on accuracy, safety, cost and reliability.

## Ask an agent to do it

<figure class="gif">
  <img loading="lazy" src="/assets/gifs/agent-excel-merge-en.gif" alt="Claude Code with the de-arsenal plugin, asked to merge three employee CSVs and drop duplicate IDs: it profiles the files, writes UTF-8 copies, previews and publishes, and reports 480 rows to 400 with leading zeros kept.">
  <figcaption>Asked to combine three files and remove duplicates, the agent profiles the files, previews the result and reports the row counts.</figcaption>
</figure>

```text
/plugin marketplace add Meerkatia/skills
/plugin install de-arsenal@meerkatia
```

The skills write plain YAML specs that you can read and edit. `arsenal check` validates them without running anything. Setup for Codex, Cursor and ChatGPT is in the [README](https://github.com/Meerkatia/de-arsenal#describe-it-to-an-agent).

To check a SQL change before merging, an agent can call `libra diff` once on a fons source. Libra runs both versions in the warehouse and returns counts and totals, with the changed line from arche. On five model changes this got 15/15 answers, with 29% fewer input tokens and 32% lower cost than an agent writing its own queries, and the agent never touched the database directly. Details are on the [fons page](/projects/fons/#checking-a-change-with-libra).

## Tools in the package

Each tool can also be installed and run on its own. They pass data to each other only as Parquet files.

| Tool | What it does |
|---|---|
| Arsenal | Project CLI: `init`, `run`, `status`, `query`, and `dataset` for review and publishing |
| Pugio | Loads REST APIs, files and databases into Parquet, DuckDB, Postgres, S3 or Redshift |
| Gladius | Compiles YAML transforms to DuckDB SQL, with incremental runs |
| Libra | Compares the results of a SQL change inside the warehouse, and publishes a model only if its result passes |
| Augur | Turns questions into SQL, with an eval harness and `augur scorecard` |
| Censor | Grades a project from its files and run state, with the evidence for each finding |
| Vigil | Runs detection rules over security logs and reports ATT&CK coverage |
| Hasta | Streams Kafka or Redpanda topics, cursor APIs and a Postgres outbox in microbatches, with offsets in its own checkpoint |
| Ballista | Runs a Gladius transform on Spark on Kubernetes and commits it to Iceberg |

Onager, Scutum, Scorpio, Spatha, Aquila and Pilum make 16 packages on PyPI in total. The full list is in the [README](https://github.com/Meerkatia/de-arsenal#tools).
