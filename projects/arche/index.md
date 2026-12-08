---
layout: project
project: arche
lang: en
alt: /ko/projects/arche/
title: arche
description: "See how far a pull request reaches before you merge it. arche comments on each pull request with the downstream SQL columns, tables and files a change can reach."
---

<figure class="gif">
  <img src="/assets/gifs/arche-en.gif" alt="arche PR impact demo: a change to how amount is computed in stage.sql makes stage.orders.amount reach eight downstream columns, five verified and three inferred, summarized in a PR comment.">
  <figcaption>Before you merge: one changed column in <code>stage.sql</code> reaches eight downstream columns, five verified and three inferred, in one PR comment.</figcaption>
</figure>

arche comments on every pull request with the downstream SQL columns, tables and files its changes can reach, from a static scan of the base and head commits. Each downstream column says whether the link was verified or inferred, so a reviewer knows what to check first.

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
      - uses: KooEric/arche@v1
```

- One comment per pull request, updated on every push. A failed analysis leaves a warning and never blocks the merge.
- It runs no SQL and needs no warehouse credentials. Nothing leaves GitHub.
- `lang: ko` writes the comment in Korean. `columns: false` turns column lineage off.

## Map a codebase you didn't write

<figure class="gif">
  <img src="/assets/gifs/arche-map-en.gif" alt="arche codebase map demo: repository overview, key files, dependency map, a screen control linked to lines in app.js, mart.revenue column lineage, and the evidence app.js:4-8 matched against the real code.">
  <figcaption>The map: key files, dependencies, screen to code and column lineage. Every claim cites a source line.</figcaption>
</figure>

arche is also an Agent Skill. It scans a repository and builds an offline report of key files, dependencies, feature flows and column lineage, with every claim pinned to a source line. Python 3.9 or later.

```text
/plugin marketplace add KooEric/arche
/plugin install arche@arche
```

Then open the repository and run `/arche:arche`. Codex users can install it with `$skill-installer https://github.com/KooEric/arche/tree/main/skills/arche`. See the [example reports](https://kooeric.github.io/arche/) for what it produces on two sample repositories.

## Works with

With `--fons`, arche maps the SQL tables in a repository to fons sources, and Libra can name the code change that likely caused each data difference from two arche snapshots.
