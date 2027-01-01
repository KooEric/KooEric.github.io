---
layout: project
project: arche
lang: en
alt: /ko/projects/arche/
title: "arche: map a repository and see which SQL columns a pull request affects"
image: /assets/meerkatia/arche.webp
description: "Paste a public repository into the browser to get a map of its code. arche also comments on each pull request with the downstream SQL columns, tables and files the change can reach, so reviewers know what to check before merging."
canonical_url: https://meerkatia.github.io/projects/arche/
sitemap: false
---

<figure class="gif">
  <img src="/assets/gifs/arche-web-en.gif" width="1120" height="700" alt="The arche web page: pallets/flask is typed in and its map appears, src is selected to show what imports it, the Hotspots tab lists the files to review first, then dbt-labs/jaffle_shop_duckdb is drawn and its Data flow tab shows which tables feed customers.">
  <figcaption>A real run on arche 1.12.0 at normal speed: <code>pallets/flask</code>, then the tables of <code>dbt-labs/jaffle_shop_duckdb</code>.</figcaption>
</figure>

Paste the address of a public repository into the [web version](https://meerkatia.github.io/arche/web/?lang=en) and arche draws its map in your browser. You do not install anything or sign in. The map shows which parts use which, the files to review first, and how SQL tables feed each other. arche marks each link as confirmed or inferred. It does not run the code, and no language model takes part in the scan.

It reads Python, TypeScript, JavaScript, Go, Rust, Java, Kotlin, Dart, Terraform, Jsonnet, SQL and dbt.

## Map private code on your machine

```text
/plugin marketplace add Meerkatia/skills
/plugin install arche@meerkatia
```

Open the repository in Claude Code and run `/arche:arche`. Your agent names the parts and writes what each one does. For Codex, run `codex plugin marketplace add Meerkatia/skills`, then `codex plugin add arche@meerkatia`. In a terminal, `uv tool install meerkatia-arche` installs the `arche` command. Each needs Python 3.9 or later. The [example reports](https://meerkatia.github.io/arche/) show the output for two sample repositories.

## On a pull request

<figure class="gif">
  <img src="/assets/gifs/arche-en.gif" alt="arche PR impact demo: a change to how amount is computed in stage.sql makes stage.orders.amount reach eight downstream columns, five verified and three inferred, summarized in a PR comment.">
  <figcaption>A change to one column in <code>stage.sql</code> can reach eight downstream columns. The PR comment marks five as verified and three as inferred.</figcaption>
</figure>

arche compares the base and head commits of a pull request without running them, and posts a comment listing the downstream SQL columns, tables and files the change can reach. Each downstream column is marked as verified or inferred, so the reviewer can start with the inferred ones.

```yaml
name: arche
on:
  pull_request:
permissions:
  contents: read
  pull-requests: write
jobs:
  impact:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - uses: Meerkatia/arche@v1
```

- arche keeps one comment per pull request and updates it on every push. If the analysis fails, it leaves a warning and does not block the merge.
- It runs no SQL and needs no warehouse credentials. The comment goes through the GitHub API, and the report stays a workflow artifact.
- Set `lang: ko` for a Korean comment, or `columns: false` to turn off column lineage.

## Data flow: from source tables to results

<figure>
  <img src="/assets/arche/data-flow-en.png" alt="arche map, Data flow tab on dbt-labs/jaffle_shop_duckdb: three CSV seeds of 100, 99 and 113 rows at the top, three staging models below, and the customers and orders results at the bottom. customers is selected, its three inputs light up, and the side panel shows its join at models/customers.sql:42 and its aggregate at line 29." loading="lazy">
  <figcaption>dbt Labs' sample shop on DuckDB. Selecting <code>customers</code> lights up the three tables it reads and lists the lines where it joins and aggregates.</figcaption>
</figure>

A repository whose SQL or dbt files build tables gets a **Data flow** tab in its map. Tables are laid out top to bottom: sources, then the models that change the data, then the result tables nothing else reads. Each card says what its SQL does (join, aggregate, filter, window, rename) and how many columns and dbt tests it has. Select a card to light up where its data comes from and where it goes, with the `file:line` of each step. arche reads the SQL without running it, so row counts appear only for CSV files in the repository, such as dbt seeds. A repository with more than 40 tables opens on one result table and the tables it is made from. It also follows streaming code: a Kafka topic, the Spark job that reads it, the Iceberg or Delta table it writes, and the order an Airflow DAG runs its tasks. The [jaffle_shop map](https://meerkatia.github.io/arche/gallery/jaffle_shop_duckdb/map.html#tables) and the other gallery maps below have the tab.

## Maps of real repositories

These maps were made with the arche skill on four public repositories: two dbt projects, a FastAPI and React app, and a Python library. Each opens in the browser; try a flow, the search box or a column path. The pictures are the map's own **Export › Share card**, a 1200×630 image for a post or a link preview.

{% include arche-gallery.html %}

All four, with their reports, pinned commits and licences, are in the [map gallery](https://meerkatia.github.io/arche/gallery/). To map another public repository without installing arche, paste its address into the [web version](https://meerkatia.github.io/arche/web/?lang=en).

## With fons: answers in your company's definitions

<figure>
  <img src="/assets/arche/same-question-en.png" alt="Same question asked three times: Claude with fons only answered 581, 2,592 and 4,260 active customers; with fons + arche it answered 1,834 each time." loading="lazy">
</figure>

[fons](/projects/fons/) lets an AI agent query your data read-only, but it cannot know what your company means by "active customer". That lives in the SQL code. arche reads it and writes `fons-context.json`, and `fons mcp --context` hands it to the agent when the session starts. Asked six such questions three times each, Claude Code (Sonnet 5.5) with fons alone got 0/18 right and with fons + arche 18/18, using about half the input tokens of a shell agent that read the code itself. With 200 SQL models on TPC-H data it was 3/18 against 18/18, at half the shell agent's cost. The [demo, recording and limits](https://github.com/Meerkatia/arche/tree/main/docs/examples/with-fons) are in the arche repository, and the full table is on the [fons page](/projects/fons/#with-arche).

## With fons and DE Arsenal

With `--fons`, arche matches the SQL tables in a repository to fons sources. Given two arche snapshots, Libra can point to the code change that most likely caused each data difference.

arche also writes `fons-context.json`, a summary of the joins, kept rows and column expressions in the SQL, which `fons mcp --context` hands to an agent at the start of a session. On questions that need the company's definitions, an agent with this context got 18/18 with less than half the input tokens of an agent reading the code itself, and 0/18 without it. Libra uses the same runs to name a filter or join whose condition changed. The numbers are on the [fons page](/projects/fons/#with-arche).
