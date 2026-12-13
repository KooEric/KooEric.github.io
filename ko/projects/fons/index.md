---
layout: project
project: fons
lang: ko
alt: /projects/fons/
title: "fons: 여러 데이터 소스를 SQL 한 번으로 조회하는 CLI와 MCP 서버"
image: /assets/icons/fons-card-ko.png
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

fons를 설치한 뒤 에이전트에 스킬을 추가하세요. 에이전트가 셸에서 fons 명령을 읽기 전용으로 실행하고, 마스킹과 소스 정책도 그대로 적용됩니다.

Claude Code에서는:

```text
/plugin marketplace add KooEric/fons
/plugin install fons@fons
```

Codex에서는 아래처럼 설치한 뒤 Codex를 재시작합니다.

```text
$skill-installer install https://github.com/KooEric/fons/tree/main/plugins/fons/skills/fons
```

MCP 도구로 쓰려면 같은 마켓플레이스에서 `fons-mcp@fons`를 설치하거나 서버를 직접 추가하세요.

```bash
claude mcp add fons -- fons mcp
```

Claude Desktop, Cursor 등 다른 클라이언트 설정은 [docs/mcp.md](https://github.com/KooEric/fons/blob/main/docs/mcp.md)를 참고하세요.

## 토큰 사용량

에이전트가 DB를 직접 읽을 때보다 fons를 거칠 때 토큰을 덜 쓰는지 측정했습니다. Claude Code(Sonnet)에 분석 질문 10개를 세 번씩 풀게 하고, 셸만 준 경우와 fons만 준 경우를 비교했습니다. 답은 모두 정답 쿼리와 맞춰 채점했습니다.

| 환경 | 접근 방법 | 정답 | 입력 토큰(중앙값) | 턴(중앙값) | 30회 비용 |
|---|---|---|---|---|---|
| Redshift(Postgres로 대체) | `psql` | 29/30 | 14,954 | 5 | $0.338 |
| Redshift(Postgres로 대체) | fons | 30/30 | 11,798 | 4 | $0.337 |
| 로컬 SQLite 파일 | `sqlite3` | 30/30 | 8,950 | 3 | $0.255 |
| 로컬 SQLite 파일 | fons | 30/30 | 6,396 | 2 | $0.278 |

두 환경 모두 fons 쪽이 입력 토큰과 턴이 적었습니다. 로컬 소스는 fons가 세션을 시작할 때 테이블과 컬럼을 미리 알려 주기 때문에, 에이전트가 대개 쿼리 한 번으로 답했고 입력 토큰이 `sqlite3`보다 29% 적었습니다. 웨어하우스에서는 `psql`이 처음에 다른 스키마에서 테이블을 찾은 반면, fons는 호출 한 번으로 모든 테이블과 컬럼을 확인했고 입력 토큰이 21% 적었습니다. 비용은 웨어하우스에서 같았고 로컬 파일에서는 fons가 9%쯤 비쌌습니다. 세션을 시작할 때 보내는 스키마가 프롬프트 캐시에 쓰이는데, 두 턴짜리 세션에서는 이 캐시 쓰기 비용이 아낀 캐시 읽기보다 크기 때문입니다. 측정한 fons는 다음 릴리스에 들어갈 버전입니다. 질문, 데이터, 실행 스크립트, 원본 기록은 [fons PR #18](https://github.com/KooEric/fons/pull/18)의 `bench/tokens`에 있습니다.

### arche와 함께 쓰기

"순매출", "활성 고객"처럼 회사의 정의를 알아야 답할 수 있는 질문이 있습니다. "매출"이 배송 완료 주문만 뜻하는 경우도 그렇습니다. [arche](/ko/projects/arche/)는 저장소의 SQL을 읽고, 코드가 만드는 테이블마다 읽는 테이블, 조인 조건, 남기는 행, 컬럼 계산식을 정리합니다. `fons mcp --context`는 이 요약을 세션을 시작할 때 에이전트에게 넘깁니다. 이런 질문 6개를 세 번씩 물었고, 셸 에이전트에게는 분석 코드(SQL 모델 4개) 사본을 줬습니다.

| 접근 방법 | 정답 | 입력 토큰(중앙값) | 턴(중앙값) | 18회 비용 |
|---|---|---|---|---|
| `sqlite3`와 코드 | 18/18 | 14,704 | 4 | $0.225 |
| fons, 맥락 없음 | 0/18 | 10,556 | 4 | $0.295 |
| fons와 arche 맥락 | 18/18 | 6,822 | 2 | $0.160 |

맥락이 있으면 에이전트가 쿼리 한 번으로 답했고, 입력 토큰은 셸 에이전트보다 54%, 비용은 29% 적었습니다. 셸 에이전트는 먼저 모델 파일을 찾아 읽어야 했습니다. 맥락 없이 fons만 쓰면 정의를 알 방법이 없어서 모두 틀렸습니다. 예제 코드는 작은 파일 4개라서, 저장소가 클수록 셸 에이전트가 코드를 읽는 비용은 더 커집니다.

fons 0.5와 arche 1.9에서 세션마다 드는 고정 비용을 줄였습니다. 도구 정의를 줄였고, 모델이 많은 저장소는 맥락을 한 줄만 넣고 정의는 필요할 때 꺼내 씁니다. 공개 데이터인 TPC-H에서 모델 6개, 40개, 200개로 재 보니, fons + arche는 코드를 가진 셸 에이전트보다 질문당 입력 토큰이 34~44% 적었고 비용은 8~34% 적었으며, 모든 질문을 맞혔습니다. 전체 표는 [벤치마크 글 2편](/ko/projects/fons/blog/ai-agent-accuracy-safety-tokens/)에 있습니다.

### Libra로 변경 확인하기

[de-arsenal](/ko/projects/de-arsenal/)의 Libra는 SQL 모델의 이전 버전과 새 버전을 웨어하우스 안에서 실행하고, 건수와 합계만 돌려줍니다. fons 소스를 그대로 읽을 수 있고, 두 커밋의 arche 실행 결과를 주면 차이마다 원인일 가능성이 있는 줄을 알려 줍니다. 조건이 바뀐 필터 같은 것입니다. 마지막 커밋에서 모델 하나를 바꾼 저장소를 에이전트에게 주고, 이 변경이 결과를 어떻게 바꾸는지 물었습니다. 행 수, 또는 합계가 얼마나 달라지고 몇 행이 바뀌는지입니다. 변경은 5건이고, 결과가 바뀌지 않는 리팩터링 1건을 포함했습니다. 각각 세 번씩 실행했습니다.

| 접근 방법 | 정답 | 입력 토큰(중앙값) | 턴(중앙값) | 15회 비용 |
|---|---|---|---|---|
| `sqlite3`와 `git` | 15/15 | 12,714 | 4 | $0.179 |
| fons 소스에서 Libra, arche와 함께 | 15/15 | 9,006 | 3 | $0.122 |

두 방법 모두 전부 맞혔습니다. 셸 에이전트는 diff를 읽고 변경 전후 쿼리를 직접 작성했습니다. Libra 에이전트는 `libra diff`를 한 번 호출하고 그 숫자를 보고했으며, 입력 토큰은 29%, 비용은 32% 적었습니다. 또 Libra 에이전트는 데이터베이스에 직접 접근하지 않았습니다. 셸에서 실행할 수 있는 명령이 `libra`, `git`, `cat`뿐이었습니다. 변경이 작고 데이터가 로컬 파일이었으므로, 큰 모델이나 원격 웨어하우스는 이 숫자에 포함되지 않습니다. 측정한 Libra와 arche는 [de-arsenal PR #130](https://github.com/KooEric/de-arsenal/pull/130)과 [arche PR #52](https://github.com/KooEric/arche/pull/52)에 있고, 원본 기록은 fons PR #18의 `bench/tokens`에 있습니다.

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
