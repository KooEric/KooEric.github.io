---
layout: post
title: "stage.sql 한 줄, 다운스트림 컬럼 여덟 개"
date: 2026-12-08 02:00:00 +0900
lang: ko
project: arche
project_name: arche
permalink: /ko/projects/arche/blog/pr-impact/
alt: /projects/arche/blog/pr-impact/
redirect_from:
  - /ko/arche-pr-impact/
image: /assets/arche/pr-comment-ko.png
description: "PR이 영향을 주는 SQL 컬럼을 머지 전에 리뷰어에게 알려 주는 GitHub Action입니다."
---
{% raw %}
<p>staging 테이블의 식 하나를 바꾸는 PR을 올립니다. 원천 데이터의 금액 단위가 센트로 바뀌어서 100으로 나눕니다.</p>

<pre class="diff"><code>  CREATE TABLE stage.orders AS
<span class="del">- SELECT o.id AS order_id, o.cust_id, o.amt AS amount, o.status, o.ts</span><span class="add">+ SELECT o.id AS order_id, o.cust_id, o.amt / 100 AS amount, o.status, o.ts</span>  FROM raw.orders o
  WHERE o.deleted = false;</code></pre>

  <p>diff에는 <code>dags/sql/stage.sql</code> 한 줄만 보입니다. 리뷰어는 계산이 맞는지 보고 승인합니다. 작성자도 리뷰어도 이 파일에 의존하는 SQL 파일 일곱 개는 열어 보지 않았고, 그중 하나는 이 금액으로 만든 합계로 고객 순위를 매깁니다.</p>

  <p>arche는 PR의 두 커밋을 읽고 다음 댓글을 남깁니다.</p>

  <figure class="wide">
    <img src="/assets/arche/pr-comment-ko.png" width="1660" height="1840" loading="lazy"
         alt="PR에 남은 arche 댓글: dags/sql/stage.sql에서 stage.orders.amount의 정의가 바뀌었고, 다운스트림 컬럼 여덟 개에 닿을 수 있습니다. 다섯 개는 검증됨, 세 개는 추론됨(확인 필요)입니다. mart.revenue는 이 컬럼을 정렬 키로 씁니다. stage.sql에 의존하는 파일은 일곱 개입니다.">
    <figcaption>위 변경에 arche가 남긴 댓글입니다. arche 저장소의 컬럼 리니지 예제로 돌렸습니다.</figcaption>
  </figure>

  <h2>댓글 읽는 법</h2>

  <ul class="legend">
    <li><strong>바뀐 컬럼.</strong> <code>stage.orders.amount</code>의 정의가 바뀌었고, 정의한 파일이 함께 나옵니다. 새로 생긴 컬럼과 사라진 컬럼도 같은 표에 나옵니다.</li>
    <li><strong>검증됨.</strong> arche가 SQL을 한 단계씩 따라가 <code>mart.paid.amount</code>, <code>mart.balances.balance</code>까지 연결을 확인했습니다. 빠르게 훑어봐도 됩니다.</li>
    <li><strong>추론됨 · 확인 필요.</strong> 이름은 일치하지만 모든 단계를 따라가지는 못했습니다. <code>mart.revenue.net_amount</code>는 <code>orders</code>라는 이름을 다시 쓰는 CTE를 거쳐 <code>amount</code>를 읽습니다. 이런 컬럼부터 확인하세요.</li>
    <li><strong>키로 쓰는 테이블.</strong> <code>mart.revenue</code>는 <code>amount</code>로 만든 합계로 윈도를 정렬합니다. 단위가 바뀌면 눈에 띄는 값 변화 없이 <code>rank_in_region</code> 순서가 바뀔 수 있습니다.</li>
    <li><strong><code>{{…}}</code></strong>는 Airflow 변수로 정하는 스키마처럼 실행 시점에 정해지는 이름의 일부입니다. arche는 컬럼을 버리지 않고, 이름의 어느 부분이 실행 시점에 정해지는지 보여 줍니다.</li>
  </ul>

  <p>컬럼 아래에는 <code>stage.sql</code>에 의존하는 파일 일곱 개가 나옵니다. 정적 참조로 찾은 후보이며, 실제 실행 경로를 보장하지는 않는다고 댓글에 함께 적혀 있습니다.</p>

  <h2>동작 방식</h2>

  <p>arche는 SQL을 실행하지 않습니다. base 커밋과 head 커밋의 파일을 파싱해 각각 컬럼 리니지를 만들고, 두 그래프를 비교한 차이를 댓글로 씁니다.</p>

  <div class="two-col">
    <div>
      <h3>따라가는 것</h3>
      <ul>
        <li>CTE와 서브쿼리</li>
        <li><code>UNION</code>, <code>INSERT … SELECT</code>, <code>MERGE</code></li>
        <li>dbt <code>ref()</code>와 <code>source()</code></li>
        <li>Jinja 템플릿이 들어간 Airflow, Hive SQL</li>
      </ul>
    </div>
    <div>
      <h3>따라가지 않는 것 (댓글에 표시)</h3>
      <ul>
        <li>파이썬 문자열로 조립한 SQL</li>
        <li>매크로가 만드는 컬럼</li>
        <li>기본 스키마, 저장소 밖에서 정의한 뷰</li>
        <li><code>ALTER</code>로 바꾼 이름</li>
      </ul>
    </div>
  </div>

  <p>GitHub 러너에 있는 Python 3.9 표준 라이브러리만 씁니다. 패키지 설치나 웨어하우스 자격 증명이 필요 없고, GitHub 밖으로 아무것도 보내지 않습니다. 댓글은 GitHub API로 남기고, 리포트는 워크플로 아티팩트로 남습니다.</p>

  <h2>설정</h2>

  <p>워크플로 파일 하나를 추가합니다. <code>fetch-depth: 0</code>이 있어야 비교할 base 커밋을 읽을 수 있습니다.</p>

<pre><code>name: arche
on:
  pull_request:
concurrency:
  group: arche-${{ github.event.pull_request.number }}
  cancel-in-progress: true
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
        with:
          lang: ko</code></pre>

  <ul>
    <li>PR마다 댓글 하나를 유지하고, 푸시할 때마다 내용을 갱신합니다.</li>
    <li>분석이 실패하면 경고만 남기고 머지를 막지 않습니다.</li>
    <li>포크에서 온 PR은 토큰이 읽기 전용이므로 결과를 Job Summary에 남깁니다.</li>
    <li>전체 HTML 리포트는 <code>arche-report</code> 아티팩트로 올라갑니다. <code>upload-report: false</code>로 끌 수 있습니다.</li>
    <li><code>lang: ko</code>를 지정하면 댓글이 한국어로 작성되고, <code>columns: false</code>를 지정하면 컬럼 리니지를 끄고 파일 영향만 표시합니다.</li>
  </ul>

  <h2>배경</h2>

  <p>arche는 처음 보는 저장소의 구조를 정리하는 Agent Skill로 시작했습니다. 핵심 파일, 의존성, 기능 흐름, 컬럼 리니지를 오프라인 HTML 리포트로 만들고, 모든 설명에 소스 줄을 붙입니다. PR 댓글은 같은 스캔을 두 커밋에 돌린 결과입니다. Claude Code에서는 다음 두 줄로 설치합니다.</p>

<pre><code>/plugin marketplace add Meerkatia/skills
/plugin install arche@meerkatia</code></pre>

  <p>스킬이 만드는 결과물은 <a href="https://meerkatia.github.io/arche/">예제 리포트</a>에서 볼 수 있습니다.</p>

  <p class="end">arche는 MIT 라이선스입니다. dbt나 Airflow 저장소에서 리니지가 끊기는 곳이 있으면, 해당 SQL 예시와 함께 <a href="https://github.com/Meerkatia/arche/issues">이슈</a>를 남겨 주세요.</p>
{% endraw %}
