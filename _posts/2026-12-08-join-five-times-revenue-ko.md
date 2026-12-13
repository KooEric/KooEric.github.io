---
layout: post
project: de-arsenal
project_name: DE Arsenal, Libra
alt: /projects/de-arsenal/blog/join-five-times-revenue/
title: "매출을 다섯 배로 부풀리고도 CI를 통과한 JOIN 한 줄"
date: 2026-12-08 01:00:00 +0900
lang: ko
permalink: /ko/projects/de-arsenal/blog/join-five-times-revenue/
redirect_from:
  - /ko/join-five-times-revenue/
image: /assets/de-arsenal-social.png
description: "LEFT JOIN 한 줄이 행을 네 배, 매출을 다섯 배로 늘렸습니다. 코드 리뷰와 CI는 통과했지만, PR에서 결과를 비교하자 문제가 드러났습니다."
---

AI 어시스턴트에게 주문 모델에 반품 플래그를 추가해 달라고 하면 대개 이런 SQL이 나옵니다.

```sql
SELECT o.o_orderkey, o.o_custkey, o.o_orderdate, o.o_totalprice, l.l_returnflag
FROM orders o
LEFT JOIN lineitem l ON l.l_orderkey = o.o_orderkey
WHERE o.o_orderdate >= DATE '1995-01-01'
```

쿼리는 읽기 쉽고 실행도 됩니다. 새 컬럼의 타입이 맞고, `o_orderkey`에 NULL이 없고, 모델이
빌드되고, CI도 통과합니다. 리뷰어 대부분은 승인할 겁니다.

하지만 결과는 틀렸습니다. 주문 하나에 라인 아이템이 여러 개라서, 이 JOIN은 주문을 라인 수만큼
반복합니다. TPC-H(스케일 0.1, 1995년 이후 주문)에서 모델은 81,870행에서 327,476행이
됩니다. 이 모델의 `o_totalprice`를 합산하는 다운스트림 쿼리는 116억 대신 582억을 보여 주는데,
실제 매출의 다섯 배입니다. 오류나 NULL 없이 대시보드 숫자만 커집니다.

실제 장애가 아니라 공개 벤치마크 데이터로 재현한 예시지만, 이런 변경은 흔합니다. SQL로는
문제가 없는데 데이터는 틀리게 만드는 한 줄짜리 변경입니다. 코드 리뷰는 SQL을 읽고, 테스트는
누군가 미리 정해 둔 조건만 확인합니다. 결과가 어떻게 바뀌었는지는 어느 쪽도 보지 않습니다.

## 쿼리뿐 아니라 결과를 비교하기

[libra](https://github.com/Meerkatia/de-arsenal/tree/main/packages/libra)는 모델의 이전
버전과 새 버전을 웨어하우스 안에서 각각 실행하고, 결과가 어떻게 달라졌는지 알려 줍니다.
가져오는 값은 행 수, 비어 있거나 중복된 키, 한쪽에만 있는 키, 값이 바뀐 행 수, 추가 또는
삭제되거나 타입이 바뀐 컬럼 같은 집계값뿐입니다.

```bash
pip install de-libra
libra diff models/orders.sql --git main --key o_orderkey --database warehouse.duckdb
```

위 JOIN의 결과입니다.

| | |
|---|---|
| rows | 81,870 -> 327,476 (+245,606) |
| o_orderkey duplicates | 0 -> 245,606 |
| keys only before | 0 |
| keys only after | 0 |
| rows with changed values | 0 / 11,696 |
| keys not compared | 70,174 (duplicated on a side) |
| column added | l_returnflag (VARCHAR) |

SQL을 읽지 않아도 문제가 보입니다. 유일하던 `o_orderkey`에 중복이 245,606건 생겼습니다.

Databricks와 Snowflake도 같은 방식입니다(`--engine databricks`, `--engine snowflake`).
접속 정보는 환경 변수에서 읽습니다. 두 쿼리 모두 데이터가 있는 웨어하우스에서 실행되므로
샘플링하거나 데이터를 밖으로 복사하거나 SQL 방언을 변환하지 않습니다.

## 모든 PR에서 실행하기

같은 검사를 GitHub Action으로 실행하면 결과 표가 PR 댓글로 달리고, 이후 푸시할 때마다 그
댓글이 갱신됩니다.

```yaml
name: libra
on:
  pull_request:
    paths: ["models/**.sql"]
permissions:
  contents: read
  pull-requests: write
jobs:
  diff:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - uses: Meerkatia/de-arsenal@v1.0.3
        with:
          sql: models/orders.sql
          key: o_orderkey
          database: warehouse.duckdb
          fail-on: dup_keys>0
```

`fail-on: dup_keys>0`을 지정하면 댓글과 함께 체크가 실패하므로 위 JOIN이 실수로 머지되지
않습니다. 다른 조건으로는 `rows_delta!=0`, `only_before>0`(사라진 행),
`columns_removed>0` 등이 있습니다.

[KooEric/libra-demo#1](https://github.com/KooEric/libra-demo/pull/1)에서 이 변경과 Action이
남긴 댓글을 볼 수 있습니다.

## 에이전트가 SQL을 고칠 때 필요한 이유

사람이 JOIN을 쓸 때는 `lineitem`의 grain을 알고 GROUP BY를 붙이는 경우가 많습니다.
에이전트는 지난 분기의 장애를 기억하지 못합니다. 그럴듯한 쿼리를 쓰고, 실행해 보고, 오류가
없으면 성공했다고 보고합니다. 에이전트가 쓴 모든 줄을 사람이 꼼꼼히 읽는 방식은 오래가기
어렵습니다. 그보다는 grain이 바뀌었는지, 행이 사라졌는지, 컬럼 타입이 바뀌었는지처럼
리뷰어나 에이전트가 직접 확인할 수 있는 숫자를 변경마다 남기는 편이 낫습니다.

libra의 JSON 출력(`--format json`)은 에이전트가 읽기 위한 것입니다. SQL을 고친 에이전트가
자기 변경에 `libra diff`를 실행하면, 완료했다고 보고하기 전에 중복 245,606건을 발견할 수 있습니다.

## DE Arsenal의 다른 도구

libra는 한 대의 머신에서 실행하는 데이터 파이프라인 도구 모음인 [DE Arsenal](https://github.com/Meerkatia/de-arsenal)에
포함되어 있습니다. DE Arsenal에는 `kill -9`로 중단돼도 중복 없이 이어서 받는 수집 도구,
사람과 에이전트가 모두 고칠 수 있는 YAML 기반 DuckDB 변환, 게시 전에 실행되는 검사가 있습니다. Claude Code 플러그인도 제공하므로 "이 엑셀 파일들을 합치고 중복
사번을 빼 줘" 같은 요청만으로 에이전트가 파이프라인을 만들고 확인할 수 있습니다.

libra는 실험 단계라서 1.x 안에서도 옵션이 바뀔 수 있습니다. 이슈와 PR을 환영하며,
처음 기여하기 좋은 이슈에는
[good first issue](https://github.com/Meerkatia/de-arsenal/labels/good%20first%20issue)
라벨을 달아 두었습니다.

![데모 PR에 libra가 단 댓글](/assets/libra-pr-comment.png)

_English: [The JOIN that made revenue five times bigger and still passed CI](/projects/de-arsenal/blog/join-five-times-revenue/)_
