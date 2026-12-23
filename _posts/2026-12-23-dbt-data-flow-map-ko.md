---
layout: post
project: arche
project_name: arche
alt: /projects/arche/blog/dbt-data-flow-map/
title: "테이블 69개짜리 Stripe dbt 패키지, 쿼리 한 번 없이 원천부터 리포트까지 그렸다"
date: 2026-12-23 23:30:00 +0900
lang: ko
permalink: /ko/projects/arche/blog/dbt-data-flow-map/
image: /assets/arche/data-flow-ko.png
description: "arche 1.11.0 지도에 데이터 흐름 탭이 생겼습니다. 저장소의 SQL이 만드는 테이블을 위의 원천부터 아래의 결과 테이블까지 늘어놓고, SQL마다 하는 일과 그 줄을 보여 줍니다. SQL은 읽기만 하고 실행하지 않습니다."
---

지금까지 arche 지도는 저장소를 부품으로 보여 줬습니다. 폴더와 파일을 카드로, import와 테이블
읽기를 화살표로 그렸습니다. 앱이라면 이걸로 됩니다. 하지만 dbt 프로젝트에서는 데이터가 지나가는
순서대로 테이블을 보고 싶은데, 지도로는 그 순서가 보이지 않았습니다.

arche 1.11.0부터는 SQL이나 dbt 파일이 테이블을 만드는 저장소에 **데이터 흐름** 탭이 생깁니다.

## 작은 프로젝트부터

<figure>
<img src="/assets/arche/data-flow-ko.png" alt="dbt-labs/jaffle_shop_duckdb의 데이터 흐름 탭: 위에 CSV 시드 3개(100·99·113행), 가운데 stg 모델 3개, 아래에 결과 테이블 customers와 orders. customers를 고르자 읽는 테이블 셋이 켜지고, 옆 패널에 models/customers.sql:42의 조인과 29줄의 집계가 나온다." loading="lazy">
<figcaption>dbt Labs의 DuckDB 예제 상점에서 <code>customers</code>를 고른 화면.</figcaption>
</figure>

[jaffle_shop_duckdb](https://github.com/dbt-labs/jaffle_shop_duckdb)는 dbt Labs의 예제 상점입니다.
데이터 흐름 탭은 테이블 8개를 세 단으로 나눕니다. 맨 위 원천에는 CSV 시드 3개가 있고, 행 수는
arche가 파일에서 직접 셌습니다(100, 99, 113행). 그 아래에 stg 모델 3개, 맨 아래에 더 읽는 곳이
없는 결과 테이블 `customers`와 `orders`가 놓입니다.

카드마다 그 SQL이 하는 일이 붙습니다. `customers`에는 조인과 집계, 열 7개와 dbt 검사 2개가
붙어 있습니다. 이 카드를 누르면 이 테이블이 읽는 테이블 셋이 켜지고, 옆 패널에 근거가 나옵니다.
`models/customers.sql:42`의 `payments.order_id = orders.order_id` 조인과 29줄의 집계입니다.

## 실제 패키지

<figure>
<img src="/assets/arche/data-flow-stripe-ko.png" alt="fivetran/dbt_stripe의 데이터 흐름 탭을 stripe__daily_overview로 연 화면: 원천 테이블 15개가 이름 격자로 접혀 있고, 그 아래로 필터·조인·집계 표시가 붙은 가공 카드가 이어지며 하나에 SQL 못 읽음 표시가 있다. 옆 패널에 결과 테이블 12개가 나온다." loading="lazy">
<figcaption>Fivetran의 Stripe 패키지를 <code>stripe__daily_overview</code>와 그걸 만드는 테이블 37개로 연 화면.</figcaption>
</figure>

[fivetran/dbt_stripe](https://github.com/fivetran/dbt_stripe)는 실제로 운영되는 패키지입니다.
SQL이 만드는 테이블이 69개이고, 그중 12개가 결과 테이블입니다. 한 화면에 다 담을 수 없어서,
테이블이 40개를 넘으면 결과 테이블 하나와 그걸 만드는 테이블로 엽니다. 여기서는
`stripe__daily_overview`와 테이블 37개, 그중 원천이 15개입니다. 원천 15개는 한 줄에 들어가지 않아
이름 격자로 접히고, 이름을 누르면 그 경로가 켜집니다. 위쪽 메뉴에서 나머지 결과 11개로 바꿀 수
있습니다.

이 화면에서는 `invoice`, `subscription`, `int_stripe__date_spine`에 **SQL 못 읽음** 표시가
붙어 있습니다. arche의 파서가 그 문장을 읽지 못했고, 지도는 무엇을 하는지 짐작하는 대신 그렇다고
밝힙니다.

## SQL을 읽는 방법

데이터 흐름 탭은 arche가 스캔하며 이미 뽑아 둔 정보를 씁니다. SQL 파일마다 읽고 쓰는 테이블,
그리고 열마다 어디서 어떻게 오는지(조인 키, 집계, 그룹 키, 필터, 누적·순위, 이름 바꿈)입니다.
카드의 표시는 이 열 관계에서 오고, 각각 `파일:줄`이 붙습니다. arche는 데이터베이스에 접속하지
않고 SQL도 실행하지 않습니다. 그래서 행 수는 dbt 시드처럼 저장소 안에 있는 CSV에만 붙고,
웨어하우스 테이블에 몇 행이 있는지는 모릅니다.

## 써 보기

[갤러리](https://meerkatia.github.io/arche/gallery/)의 지도 네 개에 모두 이 탭이 있습니다.
[jaffle_shop 지도](https://meerkatia.github.io/arche/gallery/jaffle_shop_duckdb/map.html#tables)를
열고 카드를 눌러 보세요.

내 저장소에서는 스킬을 설치하고 `/arche:arche`를 실행하거나, 명령줄로 돌립니다.

```sh
uv tool install meerkatia-arche
arche run path/to/repo --out /tmp/arche-run --lang ko
```

결과 폴더의 `map.html`을 열고 **데이터 흐름**을 고르세요. 주소(`map.html#tables/...`)에 고른
화면이 남기 때문에, 링크를 보내면 리뷰어도 같은 화면을 봅니다.
