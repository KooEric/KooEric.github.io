---
layout: post
project: de-arsenal
project_name: DE Arsenal, Libra
alt: /projects/de-arsenal/blog/libra-check-sql-change/
title: "Libra: SQL을 바꾸면 결과가 어떻게 달라지는지 머지 전에 확인하기"
date: 2026-12-10 14:30:00 +0900
lang: ko
permalink: /ko/projects/de-arsenal/blog/libra-check-sql-change/
image: /assets/de-arsenal/libra-diff.png
description: "커밋 하나가 필터 한 줄을 지웠습니다. 행 수와 키는 그대로인데 매출은 3억 9천만 늘었습니다. Libra는 기존 SQL과 새 SQL을 데이터가 있는 DB에서 실행해 차이를 숫자로 보여 주고, 원인으로 보이는 줄을 짚어 줍니다."
---

에이전트가 매출 모델을 정리하면서 한 줄을 지웠습니다.

```diff
 WHERE o.o_orderdate >= DATE '1995-01-01'
-  AND l.l_returnflag <> 'R'
 GROUP BY o.o_custkey;
```

SQL은 그대로 실행됩니다. TPC-H(스케일 0.1)에서 이 모델의 고객 수는 변경 전후 모두 9,978명이고,
중복 키도 빈 키도 없어서 행 수 테스트와 유일성 테스트를 모두 통과합니다. 그런데 반품된 주문
항목까지 매출로 잡히면서 매출이 108.0억에서 112.0억으로 늘었습니다.

<figure>
<img src="/assets/gifs/libra-diff.gif" width="1000" height="470" alt="터미널에서 git diff로 필터 한 줄이 지워진 것을 보고, libra diff를 실행하면 행 수는 같고 4,402행의 값이 바뀌었으며 매출이 393,546,450.91 늘었고, 원인으로 9번 줄의 지워진 필터를 짚는 화면.">
<figcaption>TPC-H에서 두 커밋의 arche 결과와 함께 <code>libra diff</code>를 실제로 실행한 화면입니다.</figcaption>
</figure>

## Libra가 하는 일

Libra는 SQL 변경을 결과로 확인하는 [DE Arsenal](https://github.com/Meerkatia/de-arsenal)의
도구입니다. SQL 모델과 비교할 git 커밋, 또는 SQL 파일 두 개를 주면 데이터가 있는 DB(DuckDB,
SQLite, Databricks, Snowflake)에서 두 버전을 모두 실행하고 숫자만 돌려줍니다.

- 변경 전후의 행 수
- 비어 있거나 중복된 키, 한쪽에만 있는 키
- 컬럼별로 값이 바뀐 행 수와 컬럼 합계
- 추가되거나 삭제되거나 타입이 바뀐 컬럼

행은 DB 밖으로 나가지 않으니 샘플링이나 복사, SQL 방언 번역이 필요 없습니다. 위 실행에서는 고객
9,978명 중 4,402명의 값이 바뀌었고, `orders` 합계는 685, `revenue` 합계는 393,546,450.91 늘었습니다.

## 어느 줄 때문인지

[arche](https://github.com/Meerkatia/arche)는 SQL 저장소를 읽고 모델마다 테이블, 조인, 필터,
컬럼을 줄 번호와 함께 기록합니다. 두 커밋의 arche 결과를 Libra에 주면, 조건 문장이 바뀐 필터,
JOIN, GROUP BY를 그 변경이 일으켰을 차이 옆에 적어 줍니다. 여기서는 9번 줄,
`removed: filter lineitem.l_returnflag`입니다. SQL을 정적으로 분석해
추정한 것이어서 Libra는 이를 "likely"로 표시합니다.

```bash
python3 arche/scripts/arche.py . --out .arche/head
git worktree add /tmp/base HEAD~1 && python3 arche/scripts/arche.py /tmp/base --out .arche/base
python3 arche/scripts/changes.py --out .arche/head --base HEAD~1 --head HEAD --base-out .arche/base

libra diff models/customer_revenue.sql --git HEAD~1 --key o_custkey \
    --database tpch.duckdb --arche .arche/head --arche-base .arche/base
```

## PR에서, 그리고 에이전트에게

DE Arsenal 저장소는 GitHub Action으로도 쓸 수 있습니다. PR이 바꾼 SQL 파일에 `libra diff`를
실행하고 결과를 댓글로 남기며, 이후 푸시가 오면 같은 댓글을 고칩니다. `fail-on`을 쓰면 조건이 맞을
때 체크가 실패합니다. 행을 중복시키는 JOIN에는 `dup_keys>0`, 결과가 바뀌면 안 되는 리팩터링에는
`changed_rows>0`을 걸면 됩니다.

에이전트는 `--format json`으로 같은 결과를 읽습니다.
[에이전트 벤치마크](/ko/projects/fons/blog/ai-agent-accuracy-safety-tokens/)에서 `libra`, `git`, `cat`만
실행할 수 있는 에이전트가 모델 변경 15개를 모두 맞게 설명했고, `sqlite3`와 `git`을 쓴 에이전트보다
입력 토큰은 29%, 비용은 32% 적게 들었습니다. 제 앱의 데이터에서는 실제 리포트 변경 세 가지를 9번
모두 맞게 확인했고, 비용은 $0.26으로 셸 에이전트의 $0.41보다 낮았습니다. 이 에이전트는 DB에 직접
접근하지 않았습니다.

## 첫 글 이후 바뀐 것

[첫 Libra 글](/ko/projects/de-arsenal/blog/join-five-times-revenue/)에서는 매출을 다섯 배로 부풀린
JOIN을 다뤘습니다. 그 뒤로 이런 기능이 생겼습니다.

- 위에서처럼 arche 결과로 원인으로 보이는 줄을 짚습니다.
- `--engine sqlite`로 SQLite 문법 그대로 실행합니다. Cloudflare D1 데이터베이스의 로컬 사본 같은
  경우에 씁니다. DE Arsenal 1.5.0에서 추가했습니다.
- 모델 파일이 저장소에 있는 그대로 `CREATE TABLE ... AS`나 `INSERT` 문이어도 됩니다.
- `--key` 없이도 행 수, 컬럼 합계, 스키마는 비교합니다.
- `--contract`로 두 결과를 "유일", "null 없음" 같은 규칙에 비춰 채점하고, 변경으로 깨진 규칙을
  알려 줍니다.

## 써 보기

위 모델을 변경 전후로 커밋한 git 저장소에서 실행합니다.

```bash
pip install de-libra duckdb
python3 -c "import duckdb; c = duckdb.connect('tpch.duckdb'); c.execute('INSTALL tpch; LOAD tpch; CALL dbgen(sf=0.1)')"
libra diff models/customer_revenue.sql --git HEAD~1 --key o_custkey --database tpch.duckdb
```

Libra는 실험 단계라 1.x 안에서도 옵션이 바뀔 수 있습니다. 전체 옵션은
[Libra README](https://github.com/Meerkatia/de-arsenal/tree/main/packages/libra)에 있습니다. 이슈와
PR을 환영합니다.

_English: [Libra: see what a SQL change does to the result before you merge it](/projects/de-arsenal/blog/libra-check-sql-change/)_
