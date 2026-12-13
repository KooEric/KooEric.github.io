---
layout: project
project: de-arsenal
lang: en
alt: /ko/projects/de-arsenal/
title: "DE Arsenal: resumable data pipelines and SQL result diffs"
image: /assets/icons/de-arsenal-card-en.png
description: "DE Arsenal runs data pipelines that resume after a crash and shows what a change would publish, including results of SQL an AI changed."
---

<figure class="gif">
  <img src="/assets/gifs/kill-rerun.gif" alt="pugio run killed with kill -9 halfway through 80 API pages, then the same command: 30 pages skipped, 50 written, 80,000 rows and 80,000 distinct IDs.">
  <figcaption>A run is stopped with <code>kill -9</code> partway through 80 API pages. Running the same command again skips the 30 finished pages and ends with 80,000 rows and 80,000 distinct IDs.</figcaption>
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
- Augur turns questions into SQL. If you configure an AI gateway, Augur sends its model calls through it, and `augur scorecard` scores each eval run on accuracy, safety, cost and reliability.

## Ask an agent to do it

<figure class="gif">
  <img loading="lazy" src="/assets/gifs/agent-excel-merge-en.gif" alt="Claude Code with the de-arsenal plugin, asked to merge three employee CSVs and drop duplicate IDs: it profiles the files, writes UTF-8 copies, previews and publishes, and reports 480 rows to 400 with leading zeros kept.">
  <figcaption>Asked to combine three files and remove duplicates, the agent profiles the files, previews the result and reports the row counts.</figcaption>
</figure>

In Claude Code:

```text
/plugin marketplace add KooEric/de-arsenal
/plugin install de-arsenal@de-arsenal
```

In Codex, then restart Codex:

```text
$skill-installer install https://github.com/KooEric/de-arsenal/tree/main/skills/de-arsenal
```

The skills write plain YAML specs that you can read and edit. `arsenal check` validates them without running anything. Both install the same guides. Setup for Cursor and ChatGPT is in the [README](https://github.com/KooEric/de-arsenal#describe-it-to-an-agent).

To check a SQL change before merging, an agent can call `libra diff` once on a fons source. Libra runs both versions in the warehouse and returns counts and totals, with the changed line from arche. On five model changes this got 15/15 answers, with 29% fewer input tokens and 32% lower cost than an agent writing its own queries, and the agent never touched the database directly. Details are on the [fons page](/projects/fons/#checking-a-change-with-libra).

## Tools in the package

Each tool can also be installed and run on its own. They pass data to each other only as Parquet files.

| Tool | What it does |
|---|---|
| Arsenal | Project CLI: `init`, `run`, `status`, `query`, and `dataset` for review and publishing |
| Pugio | Loads REST APIs, files and databases into Parquet, DuckDB, Postgres, S3 or Redshift |
| Gladius | Compiles YAML transforms to DuckDB SQL, with incremental runs |
| Libra | Compares the results of a SQL change inside the warehouse |
| Augur | Turns questions into SQL, with an eval harness and `augur scorecard` |
| Censor | Grades a project from its files and run state, with the evidence for each finding |
| Vigil | Runs detection rules over security logs and reports ATT&CK coverage |

Onager, Scutum, Scorpio, Spatha, Hasta, Ballista, Aquila and Pilum make 16 packages on PyPI in total. The full list is in the [README](https://github.com/KooEric/de-arsenal#tools).
