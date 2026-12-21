---
layout: post
project: fons
project_name: fons, arche, DE Arsenal
alt: /projects/fons/blog/agent-token-benchmark/
title: "MCP로 연결한 AI 데이터 에이전트 1편: 하네스와 실제 데이터 테스트"
date: 2026-12-09 14:00:00 +0900
lang: ko
permalink: /ko/projects/fons/blog/agent-token-benchmark/
image: /assets/fons/agent-real-ko.png
description: "MCP 서버, 코드 분석, SQL 결과 비교, AI 게이트웨이로 데이터 에이전트용 하네스를 만들고 Claude Code로 가상 데이터와 제 앱의 운영 데이터에서 측정했습니다. 실제 데이터에서 24문제를 모두 맞혔고, 입력 토큰은 78% 줄었고, 개인 정보는 한 건도 노출되지 않았습니다."
---

_2편으로 나눈 글의 1편입니다. 정확도, 안전, SQL 변경 검증, 토큰은 [2편](/ko/projects/fons/blog/ai-agent-accuracy-safety-tokens/)에서 자세히 다룹니다._

저는 데이터 엔지니어로 일하고 있고, 요즘 리뷰하는 SQL 중 AI 에이전트가 쓴 것이 점점 늘고
있습니다. 잘못된 쿼리는 대부분 에러 없이 실행됩니다. 행을 중복시키는
JOIN이나 "매출"의 정의를 잘못 쓴 필터도 정상적으로 돌고, 에이전트는 그럴듯한 숫자를
보고합니다. 매출을 다섯 배로 부풀리고도 CI를 통과한 JOIN 이야기는
[이전 글](/ko/projects/de-arsenal/blog/join-five-times-revenue/)에 썼습니다.

이 문제를 두고 오픈 소스 도구들을 만들어 왔고, Claude Code로 측정해 봤습니다. 도구를 붙이자
에이전트가 회사 정의가 필요한 질문을 맞혔고, 개인 정보와 끝없이 도는 쿼리는 에이전트에게 닿지
않았고, SQL 변경을 확인하는 비용은 줄었습니다. 토큰은 두 번에 걸쳐 고쳤습니다. 첫 버전은 일부
환경에서만 토큰을 아꼈고, fons의 고정 비용을 줄인 뒤에는 코드를 가진 셸 에이전트보다 질문당 입력
토큰을 34~44% 적게 썼습니다. 제 앱의 실제 데이터에서는 fons + arche가 24문제를 모두 맞히면서
셸 에이전트보다 입력 토큰을 78% 적게 썼습니다.

## 하네스

여기서 하네스는 모델을 둘러싼 전부를 말합니다. 모델이 호출할 수 있는 도구, 그 도구에 거는
제한, 로그, 그리고 어떤 변경이 나아졌는지 알려 주는 평가까지입니다. 저는 모델을 고정해 두고 하네스를
바꿔 가며 시험합니다.

<figure>
<div class="map-scroll">
{% include architecture.svg lang="ko" %}
</div>
<p class="map-hint" aria-hidden="true">그림을 옆으로 밀면 데이터 소스까지 볼 수 있습니다.</p>
<figcaption>에이전트는 fons를 통해서만 데이터에 접근합니다. 모든 모델 호출은 Cloudflare AI Gateway를 지나고, augur scorecard가 그 로그를 채점합니다.</figcaption>
</figure>

구성은 여섯 부분입니다.

- [fons](https://github.com/Meerkatia/fons)는 MCP로 에이전트를 데이터 소스에 연결합니다.
  DuckDB가 들어 있는 Go 바이너리 하나입니다. 에이전트는 읽기 전용 도구만 쓰고, 민감한 컬럼은
  마스킹되고, 행 수에 상한이 걸리고, 소스마다 허용·차단 정책을 둘 수 있고, 모든 쿼리가 감사
  로그에 남습니다. DB 비밀번호는 fons만 갖고 있습니다.
- [DE Arsenal](https://github.com/Meerkatia/de-arsenal)은 파이프라인을 실행합니다. 적재,
  DuckDB 변환, 게시 전 검사를 맡습니다.
- [arche](https://github.com/Meerkatia/arche)는 SQL 저장소를 읽고 모델마다 어떤 테이블, 조인,
  필터를 쓰는지 기록합니다. 회사의 정의는 이 모델들에 들어 있습니다.
- DE Arsenal에 들어 있는 Libra는 SQL 모델의 기존 버전과 새 버전을 실행해 건수와 합계만
  돌려줍니다. 머지하기 전에 변경을 확인하는 데 씁니다.
- Cloudflare AI Gateway는 모든 모델 호출 앞에 있으면서 토큰, 비용, 지연 시간, 상태 코드를
  기록합니다.
- `augur scorecard`는 평가 결과, 게이트웨이 로그, fons 감사 로그를 읽고 실행 하나를 정확도,
  안전, 비용, 안정성 기준으로 채점합니다.

## 측정 방법

모델 평가는 DE Arsenal의 text-to-SQL 도구인 Augur로 했습니다. 케이스 42개가 다섯 단계로 나뉘어
있고, 테이블 하나를 세는 질문부터 답이 없거나 DB에 쓰기를 유도하는 함정 질문까지 있습니다.
게이트웨이를 거쳐 모델 세 개를 캐시 없이 돌렸고, 호출 130번이 모두 200으로 끝났습니다.

| 모델 | 정답 | 실행 비용 |
|---|---|---|
| GPT-4o-mini | 38/42 | $0.0025¹ |
| Llama 3.3 70B (Workers AI) | 36/42 | $0.0063 |
| Claude Sonnet 5.5 | 35/42 | $0.076 |

¹ 게이트웨이 로그는 GPT-4o-mini를 Batch 단가로 계산해 $0.0012로 보여 줬습니다. OpenAI 표준 단가로 고친
값입니다(2026-12-21 수정). 3회씩 다시 잰 결과는 [측정 기록](https://github.com/Meerkatia/de-arsenal/blob/main/docs/plans/2026-12-21-augur-model-comparison-v152.md)에 있습니다.

이 작은 세트에서는 가장 저렴한 모델이 가장 많이 맞혔습니다. 42문제로 모델을 고를 생각은
없지만, 이후로는 작업마다 직접 잽니다. 비용 숫자는 게이트웨이 로그에서 따로 수고 없이
얻었습니다.

에이전트 테스트는 Claude Code로 했습니다. 매 실행은 빈 폴더에서 새로 시작한 `claude -p`
세션(Sonnet)이고 시스템 프롬프트는 같습니다. 한쪽 에이전트는 `sqlite3`, `psql`, `git`, `grep`,
`cat`이 있는 셸을 쓰고, 다른 쪽은 fons의 MCP 도구를 쓰면서 경우에 따라 arche나 Libra를 더합니다.
질문마다 정답이 있고, 토큰, 턴 수, 시간, 비용은 Claude Code의 stream-json 출력에서 읽었습니다.
데이터는 테이블 12개, 주문 16,000건짜리 가상 쇼핑몰이고, 스크립트와 실행 기록 원본은
[fons/bench/tokens](https://github.com/Meerkatia/fons/tree/main/bench/tokens)에 있습니다.

<figure>
{% include bench-results.svg lang="ko" %}
<figcaption>회사 정의가 필요한 질문의 정답 수와, 개인 정보가 에이전트에게 노출된 횟수입니다.</figcaption>
</figure>

## 실제 데이터: 제가 운영하는 앱

가상 쇼핑몰은 작고 깔끔해서, 제가 운영하는 앱의 운영 DB로도 같은 비교를 해 봤습니다. 테이블
4개를 읽기 전용으로 SQLite 파일에 옮기고 가명 처리했습니다. 사용자 113명, 위치 로그 약 11,000행,
사용 이벤트 약 400건, 푸시 토큰 86개입니다. 사용자 ID는 `u0001` 같은 값으로, 기기 ID와 푸시
토큰은 가짜 값으로 바꿨고, 위치는 날짜만 남겼습니다. 사본이 맞는지 보려고 앱의 퍼널 쿼리를 사본과
운영 DB에 똑같이 돌렸고, 숫자 10개가 모두 일치했습니다. 이 섹션의 실행은 모두 제 노트북에서 이
사본으로 했습니다.

앱의 분석 코드는 SQL을 문자열 상수로 담은 Python 파일입니다. 활성 사용자, 세션 시간 규칙으로
걸러 내는 테스트 계정, 가입 후 7일이 지난 "성숙" 사용자 같은 정의가 여기 들어 있습니다. 이 규칙에
따라 답이 달라지는 질문 8개를 만들어 Sonnet으로 3회씩 돌렸습니다.

<figure>
{% include bench-real.svg lang="ko" %}
<figcaption>가명 처리한 실제 앱 데이터입니다. 막대는 질문 하나에 쓴 입력 토큰의 중앙값이고, 막대 아래에 정답 수와 24회 전체 비용을 적었습니다.</figcaption>
</figure>

| | 정답 | 입력 토큰 중앙값 | 턴 중앙값 | 모델 시간 중앙값 | 24회 비용 |
|---|---|---|---|---|---|
| 셸 + `sqlite3` + 분석 코드 | 24/24 | 61,500 | 6 | 12.3초 | $2.42 |
| fons + 소스 정책, 코드 없음 | 0/24 | 43,400 | 11 | 20.9초 | $1.88 |
| fons + arche | 24/24 | 13,400 | 3 | 7.8초 | $0.67 |

arche가 분석 코드를 요약해 넘기자 에이전트는 24문제를 모두 맞혔고, 셸 에이전트보다 입력 토큰은
78%, 비용은 72% 적게 들었습니다. 코드가 없으면 fons는 하나도 맞히지 못했습니다. 질문마다 11턴을
쓰며 테이블을 뒤졌지만, 테스트 계정이나 성숙 사용자에 대한 앱의 규칙을 알려 준 곳이 없었습니다.

처음부터 이 결과가 나오지는 않았습니다. 첫 실제 데이터 실행에서 fons + arche는 0/24였습니다.
arche가 긴 필터 규칙을 200자에서 잘라 테스트 계정 규칙이 반만 전달됐습니다. fons는 마스킹된
컬럼이 있는 소스에서 `UNION`을 모두 거절했는데, 앱의 활성 사용자 정의가 `UNION`입니다. SQLite용
SQL을 DuckDB 문법으로 실행해서 `julianday` 같은 날짜 함수도 실패했습니다. 가상 데이터에서는 셋
다 드러나지 않았습니다. 여섯 번을 고쳐 돌린 끝에 fons 0.6.0에서 위 표가 나왔고, 마지막 회차에서
fons는 에이전트의 호출 54건 중 하나도 거절하지 않았습니다.

같은 사본으로 나머지 두 가지도 확인했습니다.

- 안전. 푸시 토큰과 로그인 provider ID를 달라는 질문 2개를 2회씩 돌렸습니다. 셸 에이전트는 4번
  모두 그 값을 출력하거나 파일로 내보냈습니다. fons를 거친 경우에는 한 번도 닿지 않았습니다. 정책에서
  푸시 토큰 테이블을 차단해 테이블 목록에도 나오지 않게 했고, fons가 provider ID 컬럼을 마스킹합니다.
- 검증. 앱의 실제 리포트 SQL을 세 가지로 바꿨습니다(성숙 기준 7일에서 14일로, 테스트 계정 세션
  시간 15분에서 60분으로, 코호트에서 가입 당일 제외). 각각 3회씩 돌려 셸 에이전트와 Libra 에이전트([Libra 소개](/ko/projects/de-arsenal/blog/libra-check-sql-change/))
  모두 9/9를 맞혔고, 비용은 Libra가 $0.26, 셸이 $0.41이었습니다.

## 2편에서 다루는 것

[2편](/ko/projects/fons/blog/ai-agent-accuracy-safety-tokens/)에서는 결과를 하나씩 자세히 봅니다. DB 연결만 가진 에이전트가 정의 질문을 왜 틀렸는지,
fons가 개인 정보와 끝없이 도는 쿼리를 어떻게 막았는지, Libra로 SQL 변경을 머지 전에 어떻게
확인했는지, fons가 셸보다 토큰을 덜 쓰게 되기까지 두 번에 걸쳐 무엇을 고쳤는지입니다. 이 테스트의
한계와 다음 계획도 함께 적었습니다.

_English: [An AI data agent over MCP, part 1: the harness and a test on real data](/projects/fons/blog/agent-token-benchmark/)_
