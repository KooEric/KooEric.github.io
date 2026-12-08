---
layout: project
project: fons
lang: ko
alt: /projects/fons/
title: fons
description: "fons는 데이터 소스를 한 번 등록해 두면 SQL 한 문장으로 조회하고 조인할 수 있게 해 주고, MCP로 AI 에이전트에게 읽기 전용 접근을 제공합니다."
---

<figure class="gif">
  <img src="/assets/gifs/fons-query.gif" width="900" height="540" alt="터미널: fons add로 users.csv와 orders.csv를 등록하고, fons sql 한 번으로 둘을 조인해 플랜별 주문 수와 매출을 구한 뒤, 다른 쿼리에서 email 컬럼이 점 세 개로 마스킹되어 나오는 장면">
  <figcaption>CSV 파일 두 개를 등록하고 쿼리 하나로 조인합니다. <code>--no-mask</code> 옵션을 주지 않으면 email 컬럼은 마스킹됩니다. fons 0.2.0으로 녹화했습니다.</figcaption>
</figure>

fons에 데이터 소스를 한 번 등록하면, 그 소스를 SQL 한 문장으로 조회하거나 등록된 다른 소스와 조인할 수 있습니다. DuckDB가 들어 있는 Go 바이너리 하나로 동작하며, 서버나 데몬 없이 명령을 실행할 때마다 결과를 출력하고 종료합니다.

## 주요 기능

- `fons mcp`는 AI 에이전트에게 `list_sources`, `list_tables`, `describe`, `peek`, `query` 다섯 가지 읽기 전용 도구를 제공합니다. 호출마다 `SELECT` 한 문장만 실행되고, 민감한 컬럼은 마스킹되며, 결과 행 수에는 상한이 있습니다. 에이전트는 DB 비밀번호를 볼 수 없습니다.
- 메모리를 적게 씁니다. `fons ls`는 최대 30 MB, `fons sql "select 42"`는 최대 64 MB를 쓰고, 이 기준을 넘으면 CI가 실패합니다.
- 모든 쿼리는 메모리 제한(기본 1 GB) 안에서 실행되며, 제한을 넘으면 DuckDB가 디스크를 사용합니다.
- 쿼리에 나온 소스에만 연결합니다. 비밀번호는 설정 파일에 `${VAR}`로 적고 실제 값은 환경 변수에 둡니다.
- 소스마다 `policy`를 지정해 테이블 허용과 차단, 컬럼 마스킹, 행 수 제한을 걸 수 있습니다. CLI와 에이전트에 똑같이 적용되고, `fons log`로 어떤 클라이언트가 무엇을 읽었고 무엇이 거부됐는지 확인할 수 있습니다.

## 설치

```bash
brew tap KooEric/fons https://github.com/KooEric/fons
brew install KooEric/fons/fons
# 또는
curl -fsSL https://raw.githubusercontent.com/KooEric/fons/main/install.sh | sh
```

Linux와 macOS의 amd64, arm64용 빌드가 있습니다. 설치 스크립트는 SHA-256 체크섬을 확인합니다.

## 에이전트에서 쓰기

```bash
claude mcp add fons -- fons mcp
```

Claude Code 플러그인을 설치하면 MCP 서버와 사용법을 담은 스킬이 함께 추가됩니다.

```text
/plugin install fons --marketplace KooEric/fons
```

Claude Desktop, Cursor 등 다른 클라이언트 설정은 [docs/mcp.md](https://github.com/KooEric/fons/blob/main/docs/mcp.md)를 참고하세요.

## 지원하는 소스

| 위치 | 읽는 방식 |
|---|---|
| `./data/*.csv`, `.json`, `.parquet`, `.xlsx`, `s3://`, `https://` | DuckDB가 파일을 직접 읽음 |
| `postgres://`, `mysql://`, `./app.sqlite`, `./local.duckdb` | DuckDB로 연결 |
| `redshift://`, `trino://`(Hive, Iceberg, Delta), `presto://` | 해당 엔진에서 쿼리 실행 |
| `snowflake://`, `spark://` | 플러그인을 거쳐 해당 엔진에서 쿼리 실행 |

`fons add`에는 DBeaver나 DataGrip에서 복사한 JDBC URL을 그대로 넣어도 되고, 어떤 형식으로 저장했는지 알려 줍니다. 원격 엔진에서는 읽기 전용 트랜잭션 안에서 쿼리를 실행하고 결과만 받아 오므로, 큰 테이블을 로컬로 내려받지 않습니다.

## DE Arsenal, arche와 함께 쓰기

DE Arsenal은 같은 `sources.yaml`을 읽기 때문에, fons에 등록한 소스를 파이프라인과 Libra 비교에 그대로 쓸 수 있습니다. `arche.py REPO --fons`를 실행하면 저장소의 SQL 테이블을 fons 소스와 연결합니다.
