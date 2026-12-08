---
layout: project
project: arche
lang: ko
alt: /projects/arche/
title: arche
description: "PR이 어디까지 닿는지, 머지 전에 본다. arche는 PR마다 변경이 닿을 수 있는 하류 SQL 컬럼, 테이블, 파일을 댓글로 남깁니다."
---

<figure class="gif">
  <img src="/assets/gifs/arche-ko.gif" alt="arche PR 영향 데모: stage.sql에서 amount 계산식을 바꾸자 stage.orders.amount가 하류 컬럼 8개로 이어지고, 검증됨 5개와 추론됨 3개가 PR 댓글로 정리되는 장면">
  <figcaption>머지 전에: <code>stage.sql</code>에서 바뀐 컬럼 하나가 하류 컬럼 8개(검증됨 5, 추론됨 3)에 닿는다는 걸 PR 댓글 하나로 보여 줍니다.</figcaption>
</figure>

arche는 PR의 base와 head 커밋을 정적으로 분석해서, 변경이 닿을 수 있는 하류 SQL 컬럼, 테이블, 파일을 PR마다 댓글로 남깁니다. 하류 컬럼마다 연결이 검증됐는지 추론인지 표시하므로 리뷰어가 무엇부터 볼지 압니다.

## 저장소에 붙이기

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
        with:
          lang: ko
```

- PR마다 댓글 하나를 두고 푸시할 때마다 고칩니다. 분석이 실패해도 경고만 남기고 머지를 막지 않습니다.
- SQL을 실행하지 않고 웨어하우스 자격 증명도 필요 없습니다. GitHub 밖으로 나가는 것이 없습니다.
- `lang: ko`면 댓글이 한국어로 나옵니다. `columns: false`면 컬럼 계보를 끕니다.

## 처음 보는 코드베이스를 지도로

<figure class="gif">
  <img src="/assets/gifs/arche-map-ko.gif" alt="arche 코드 지도 데모: 레포 개요, 핵심 파일, 의존성 맵, 화면 컨트롤에서 app.js 줄로, mart.revenue 컬럼 계보, 근거 app.js:4-8을 실제 코드와 맞춰 보는 장면">
  <figcaption>코드 지도: 핵심 파일, 의존성, 화면에서 코드로, 컬럼 계보. 모든 주장에 소스 줄 근거가 붙습니다.</figcaption>
</figure>

arche는 Agent Skill이기도 합니다. 저장소를 훑어 핵심 파일, 의존성, 기능 흐름, 컬럼 계보를 담은 오프라인 리포트를 만들고, 모든 주장을 소스 줄에 고정합니다. Python 3.9 이상이 필요합니다.

```text
/plugin marketplace add KooEric/arche
/plugin install arche@arche
```

저장소를 열고 `/arche:arche`를 실행하면 됩니다. Codex에서는 `$skill-installer https://github.com/KooEric/arche/tree/main/skills/arche`로 설치합니다. 샘플 저장소 두 곳에서 만든 결과는 [예시 리포트](https://kooeric.github.io/arche/)에서 볼 수 있습니다.

## 함께 쓰기

`--fons`를 주면 arche가 저장소의 SQL 테이블을 fons 소스에 연결하고, Libra는 arche 스냅샷 두 개로 데이터 차이마다 원인이 됐을 코드 변경을 짚어 줍니다.
