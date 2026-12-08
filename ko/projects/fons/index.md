---
layout: project
project: fons
lang: ko
alt: /projects/fons/
title: fons
description: "어떤 데이터든, 바이너리 하나로 조회한다. 소스를 한 번 등록하면 SQL 한 줄로 조회하고 조인하며, MCP로 AI 에이전트에게 읽기 전용으로 넘깁니다."
---

<figure class="gif">
  <img src="/assets/gifs/fons-query.gif" width="900" height="540" alt="터미널: fons add로 users.csv와 orders.csv를 등록하고, fons sql 한 번으로 둘을 조인해 플랜별 주문 수와 매출을 구한 뒤, 다른 쿼리에서 email 컬럼이 점 세 개로 마스킹되어 나오는 장면">
  <figcaption>CSV 파일 두 개를 등록하고 쿼리 하나로 조인합니다. <code>--no-mask</code>를 주지 않으면 email 컬럼은 마스킹되어 나옵니다. fons 0.2.0으로 녹화했습니다.</figcaption>
</figure>

fons는 데이터 소스를 한 번 등록해 두면 SQL 한 줄로 조회하고, 다른 소스와도 조인하게 해 줍니다. DuckDB를 품은 Go 바이너리 하나이고, 서버도 데몬도 없습니다. 명령마다 시작해서 답하고 끝납니다.

## 왜 만들었나

- **에이전트를 위한 단 하나의 문.** `fons mcp`는 AI 에이전트에게 읽기 전용 도구 다섯 개(`list_sources`, `list_tables`, `describe`, `peek`, `query`)를 줍니다. `SELECT` 하나만 실행되고, 민감한 컬럼은 마스킹되며, 결과 행 수에 상한이 있습니다. 에이전트는 비밀번호를 보지 못합니다.
- **작다.** `fons ls`는 메모리 30 MB, `fons sql "select 42"`는 64 MB가 최대입니다. 이 예산을 넘으면 CI가 실패합니다.
- **한계가 있다.** 모든 쿼리는 메모리 제한(기본 1 GB) 안에서 돌고, 넘으면 머신을 잡아먹는 대신 디스크로 내립니다.
- **부른 것만 연다.** 쿼리는 이름을 부른 소스에만 연결합니다. 비밀번호는 `${VAR}`로 환경 변수에 둡니다.
- **읽은 기록이 남는다.** 소스별 `policy`(허용, 차단, 마스킹, 행 제한)가 CLI와 에이전트 모두에 적용되고, `fons log`로 누가 무엇을 읽었고 무엇이 거절됐는지 봅니다.

## 설치

```bash
brew tap KooEric/fons https://github.com/KooEric/fons
brew install KooEric/fons/fons
# 또는
curl -fsSL https://raw.githubusercontent.com/KooEric/fons/main/install.sh | sh
```

Linux, macOS의 amd64와 arm64를 지원합니다. 설치 스크립트는 SHA-256을 확인합니다.

## 에이전트에 붙이기

```bash
claude mcp add fons -- fons mcp
```

Claude Code 플러그인을 설치하면 서버와 사용법 스킬이 함께 들어갑니다.

```text
/plugin install fons --marketplace KooEric/fons
```

Claude Desktop, Cursor 등의 설정은 [docs/mcp.md](https://github.com/KooEric/fons/blob/main/docs/mcp.md)에 있습니다.

## 소스

| 위치 | 종류 |
|---|---|
| `./data/*.csv`, `.json`, `.parquet`, `.xlsx`, `s3://`, `https://` | 파일 |
| `postgres://`, `mysql://`, `./app.sqlite`, `./local.duckdb` | DuckDB로 읽기 |
| `redshift://`, `trino://`(Hive, Iceberg, Delta), `presto://` | 엔진에서 실행 |
| `snowflake://`, `spark://` | 플러그인을 거쳐 엔진에서 실행 |

`fons add`는 DBeaver나 DataGrip에서 복사한 JDBC URL도 받아서, 무엇으로 바꿨는지 알려 줍니다. 원격 엔진은 읽기 전용 트랜잭션 안에서 직접 쿼리를 실행하므로 10억 행짜리 테이블이 노트북으로 내려오지 않습니다.

## 함께 쓰기

DE Arsenal은 같은 `sources.yaml`을 읽으므로, 한 번 등록한 소스를 파이프라인과 Libra diff에서 그대로 씁니다. arche는 `arche.py REPO --fons`로 저장소의 SQL 테이블을 fons 소스에 연결합니다.
