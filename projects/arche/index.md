---
layout: project
project: arche
lang: en
alt: /ko/projects/arche/
title: "arche: see which SQL columns a pull request affects"
image: /assets/meerkatia/arche.webp
description: "arche comments on each pull request with the downstream SQL columns, tables and files the change can reach, so reviewers know what to check before merging."
canonical_url: https://meerkatia.github.io/projects/arche/
sitemap: false
---

<figure class="gif">
  <img src="/assets/gifs/arche-en.gif" alt="arche PR impact demo: a change to how amount is computed in stage.sql makes stage.orders.amount reach eight downstream columns, five verified and three inferred, summarized in a PR comment.">
  <figcaption>A change to one column in <code>stage.sql</code> can reach eight downstream columns. The PR comment marks five as verified and three as inferred.</figcaption>
</figure>

arche compares the base and head commits of a pull request without running them, and posts a comment listing the downstream SQL columns, tables and files the change can reach. Each downstream column is marked as verified or inferred, so the reviewer can start with the inferred ones.

## Add it to a repository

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

## Read an unfamiliar codebase

<figure class="gif">
  <img loading="lazy" src="/assets/gifs/arche-map-en.gif" alt="arche codebase map demo: repository overview, key files, dependency map, a screen control linked to lines in app.js, mart.revenue column lineage, and the evidence app.js:4-8 matched against the real code.">
  <figcaption>The report covers key files, dependencies, which code handles each screen, and column lineage. Each finding links to a source line.</figcaption>
</figure>

arche also works as an Agent Skill. It scans a repository and writes an offline HTML report on key files, dependencies, feature flows and column lineage, with a source line for each finding. It needs Python 3.9 or later.

```text
/plugin marketplace add Meerkatia/skills
/plugin install arche@meerkatia
```

Then open the repository and run `/arche:arche`. In Codex, install it with `$skill-installer https://github.com/Meerkatia/arche/tree/main/skills/arche`. The [example reports](https://meerkatia.github.io/arche/) show the output for two sample repositories.

## With fons and DE Arsenal

With `--fons`, arche matches the SQL tables in a repository to fons sources. Given two arche snapshots, Libra can point to the code change that most likely caused each data difference.

arche also writes `fons-context.json`, a summary of the joins, kept rows and column expressions in the SQL, which `fons mcp --context` hands to an agent at the start of a session. On questions that need the company's definitions, an agent with this context got 18/18 with less than half the input tokens of an agent reading the code itself, and 0/18 without it. Libra uses the same runs to name a filter or join whose condition changed. The numbers are on the [fons page](/projects/fons/#with-arche).
