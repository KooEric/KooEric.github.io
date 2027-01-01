---
layout: project
project: arche
lang: ko
alt: /projects/arche/
title: "arche: 저장소의 코드 지도와 PR이 영향을 주는 SQL 컬럼"
image: /assets/meerkatia/arche.webp
description: "공개 저장소 주소를 브라우저에 붙여넣으면 코드 지도를 그립니다. PR마다 변경이 영향을 줄 수 있는 다운스트림 SQL 컬럼, 테이블, 파일을 댓글로 남겨, 머지 전에 무엇을 확인할지 알려 줍니다."
canonical_url: https://meerkatia.github.io/ko/projects/arche/
sitemap: false
---

<figure class="gif">
  <img src="/assets/gifs/arche-web-ko.gif" width="1120" height="700" alt="arche 웹 페이지에 pallets/flask를 입력하면 지도가 나오고, src를 고르면 src를 import하는 쪽이 켜진다. 핫스팟 탭에는 먼저 볼 파일이 나온다. 이어서 dbt-labs/jaffle_shop_duckdb를 그리고 데이터 흐름 탭에서 customers를 만드는 테이블을 보여 준다.">
  <figcaption>arche 1.12.0을 실제 속도로 녹화했습니다. <code>pallets/flask</code>를 그린 뒤 <code>dbt-labs/jaffle_shop_duckdb</code>의 테이블을 봅니다.</figcaption>
</figure>

공개 저장소 주소를 [웹 버전](https://meerkatia.github.io/arche/web/?lang=ko)에 붙여 넣으면 브라우저에서 바로 지도를 그립니다. 설치나 로그인은 필요 없습니다. 지도에서 어느 부분이 어느 부분을 쓰는지, 먼저 볼 파일은 무엇인지, SQL 테이블이 서로 어떻게 이어지는지 볼 수 있습니다. 연결마다 확인한 것인지 추정한 것인지 표시합니다. 코드를 실행하지 않고, 스캔에 언어 모델도 쓰지 않습니다.

Python, TypeScript, JavaScript, Go, Rust, Java, Kotlin, Dart, Terraform, Jsonnet, SQL, dbt를 읽습니다.

## 비공개 코드는 내 컴퓨터에서

```text
/plugin marketplace add Meerkatia/skills
/plugin install arche@meerkatia
```

Claude Code에서 저장소를 열고 `/arche:arche`를 실행하세요. 에이전트가 각 부분에 이름을 붙이고 하는 일을 적습니다. Codex에서는 `codex plugin marketplace add Meerkatia/skills`와 `codex plugin add arche@meerkatia`를 차례로 실행하세요. 터미널에서만 쓰려면 `uv tool install meerkatia-arche`로 `arche` 명령을 설치합니다. 모두 Python 3.9 이상이 필요합니다. 샘플 저장소 두 곳의 결과는 [예시 리포트](https://meerkatia.github.io/arche/)에서 볼 수 있습니다.

## PR 댓글로 받기

<figure class="gif">
  <img src="/assets/gifs/arche-ko.gif" alt="arche PR 영향 데모: stage.sql에서 amount 계산식을 바꾸자 stage.orders.amount가 다운스트림 컬럼 8개로 이어지고, 검증됨 5개와 추론됨 3개가 PR 댓글로 정리되는 장면">
  <figcaption><code>stage.sql</code>의 컬럼 하나를 바꾸면 다운스트림 컬럼 8개에 영향이 갈 수 있습니다. PR 댓글에는 그중 5개가 확인된 연결, 3개가 추정으로 표시됩니다.</figcaption>
</figure>

arche는 PR의 base 커밋과 head 커밋을 실행하지 않고 비교한 뒤, 변경이 영향을 줄 수 있는 다운스트림 SQL 컬럼, 테이블, 파일을 댓글로 남깁니다. 다운스트림 컬럼마다 확인된 연결인지 추정인지 표시하므로, 리뷰어는 추정된 것부터 살펴보면 됩니다.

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
        with:
          lang: ko
```

- PR마다 댓글 하나를 유지하고, 푸시할 때마다 내용을 갱신합니다. 분석에 실패하면 경고만 남기고 머지를 막지 않습니다.
- SQL을 실행하지 않으므로 웨어하우스 접속 정보가 필요 없습니다. 댓글은 GitHub API로 남기고, 리포트는 워크플로 아티팩트로 저장합니다.
- `lang: ko`를 지정하면 댓글이 한국어로 작성되고, `columns: false`를 지정하면 컬럼 리니지 분석을 끕니다.

## 데이터 흐름: 원천 테이블에서 결과까지

<figure>
  <img src="/assets/arche/data-flow-ko.png" alt="dbt-labs/jaffle_shop_duckdb의 arche 지도, 데이터 흐름 탭: 위에 CSV 시드 3개(100·99·113행), 가운데 stg 모델 3개, 아래에 결과 테이블 customers와 orders. customers를 고르자 읽는 테이블 셋이 켜지고, 옆 패널에 models/customers.sql:42의 조인과 29줄의 집계가 나온다." loading="lazy">
  <figcaption>dbt Labs의 DuckDB 예제 상점입니다. <code>customers</code>를 고르면 이 테이블이 읽는 테이블 셋이 켜지고, 조인과 집계가 있는 줄이 나옵니다.</figcaption>
</figure>

SQL이나 dbt 파일이 테이블을 만드는 저장소는 지도에 **데이터 흐름** 탭이 생깁니다. 위에서 아래로 원천, 데이터를 바꾸는 모델, 더 읽는 곳이 없는 결과 테이블 순서로 카드를 놓습니다. 카드마다 그 SQL이 하는 일(조인, 집계, 필터, 누적·순위, 이름 바꿈)과 열 수, dbt 검사 수가 붙습니다. 카드를 누르면 데이터가 어디서 와서 어디로 가는지 켜지고, 단계마다 `파일:줄`이 나옵니다. arche는 SQL을 실행하지 않고 읽기만 하므로, 행 수는 dbt 시드처럼 저장소 안에 있는 CSV에만 붙습니다. 테이블이 40개를 넘으면 결과 테이블 하나와 그 테이블을 만드는 테이블로 열립니다. [jaffle_shop 지도](https://meerkatia.github.io/arche/gallery/jaffle_shop_duckdb/map.html#tables)를 비롯해 아래 갤러리 지도 모두에 이 탭이 있습니다.

## 실제 저장소 지도

공개 저장소 네 곳(dbt 프로젝트 둘, FastAPI·React 앱, Python 라이브러리)을 arche 스킬로 그린 지도입니다. 브라우저에서 바로 열리고, 흐름·검색·컬럼 경로를 눌러 볼 수 있습니다. 그림은 지도의 **내보내기 › 공유 카드**로 만든 1200×630 이미지로, 게시물이나 링크 미리보기에 그대로 쓸 수 있습니다.

{% include arche-gallery.html %}

리포트, 고정한 커밋, 라이선스까지 [지도 갤러리](https://meerkatia.github.io/arche/gallery/)에 모아 두었습니다. 다른 공개 저장소는 [웹 버전](https://meerkatia.github.io/arche/web/?lang=ko)에 주소를 넣으면 설치 없이 그릴 수 있습니다.

## fons와 함께: 회사 정의대로 답하는 AI

<figure>
  <img src="/assets/arche/same-question-ko.png" alt="같은 질문을 세 번: fons만 준 Claude는 활성 고객을 581, 2,592, 4,260명이라고 답했고, fons와 arche를 함께 준 Claude는 세 번 모두 1,834명이라고 답했습니다." loading="lazy">
</figure>

[fons](/ko/projects/fons/)는 AI 에이전트가 데이터를 읽기 전용으로 조회하게 해 주지만, 회사가 말하는 "활성 고객"이 무엇인지는 모릅니다. 그 정의는 SQL 코드에 있습니다. arche가 코드를 읽어 `fons-context.json`을 만들고, `fons mcp --context`가 세션을 시작할 때 이것을 에이전트에게 넘깁니다. 이런 질문 6개를 세 번씩 Claude Code(Sonnet 5.5)에 물었더니, fons만 준 경우 0/18, fons와 arche를 함께 준 경우 18/18이었고, 코드를 직접 읽은 셸 에이전트보다 입력 토큰이 약 절반이었습니다. TPC-H 데이터에 SQL 모델 200개인 저장소에서는 3/18 대 18/18이었고, 비용은 셸 에이전트의 절반이었습니다. [데모, 녹화, 한계](https://github.com/Meerkatia/arche/tree/main/docs/examples/with-fons#한국어)는 arche 저장소에, 전체 표는 [fons 페이지](/ko/projects/fons/)에 있습니다.

## fons, DE Arsenal과 함께 쓰기

`--fons` 옵션을 주면 arche가 저장소의 SQL 테이블을 fons 소스와 연결합니다. Libra는 arche 스냅샷 두 개를 비교해, 데이터 차이마다 원인일 가능성이 높은 코드 변경을 알려 줍니다.

arche는 `fons-context.json`도 만듭니다. SQL의 조인, 남기는 행, 컬럼 계산식을 정리한 파일로, `fons mcp --context`가 세션을 시작할 때 에이전트에게 넘깁니다. 회사의 정의를 알아야 하는 질문에서 이 맥락을 받은 에이전트는 18/18을 맞혔고, 코드를 직접 읽은 에이전트보다 입력 토큰이 절반 이하였습니다. 맥락이 없으면 0/18이었습니다. Libra는 같은 실행 결과로 조건이 바뀐 필터나 조인을 짚어 줍니다. 숫자는 [fons 페이지](/ko/projects/fons/)에 있습니다.
