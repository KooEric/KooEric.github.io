---
layout: post
project: de-arsenal
project_name: DE Arsenal, Augur
alt: /projects/de-arsenal/blog/cheapest-model-won-text-to-sql/
title: "31배 비싼 모델이 더 많이 틀렸습니다. 오답 17개를 열어 봤습니다"
date: 2026-12-11 23:30:00 +0900
lang: ko
permalink: /ko/projects/de-arsenal/blog/cheapest-model-won-text-to-sql/
image: /assets/de-arsenal-social.png
description: "text-to-SQL 42문제를 세 모델에 풀게 했더니 GPT-4o-mini가 38개, Llama 3.3 70B가 36개, Claude Sonnet 5.5가 35개를 맞혔고 비용은 약 31배 차이가 났습니다. 오답을 하나씩 보니 점수와 다른 이야기가 나왔습니다."
---

같은 text-to-SQL 문제 42개를 모델 세 개에 풀게 했습니다. 가장 싼 모델이 가장 많이 맞혔고, 가장
비싼 모델이 가장 적게 맞혔습니다.

| 모델 | 정답 | 전체 비용 | 정답 1개당 비용 |
|---|---|---|---|
| GPT-4o-mini | 38/42 | $0.0025 | $0.00007 |
| Llama 3.3 70B (Workers AI) | 36/42 | $0.00629 | $0.00017 |
| Claude Sonnet 5.5 | 35/42 | $0.0761 | $0.0022 |

Sonnet은 GPT-4o-mini보다 약 31배 비쌌고 3문제를 더 틀렸습니다. 틀린 답 17개를 하나씩 열어 보니
점수표에 없는 것이 세 가지 나왔습니다.

## 추가 측정: 모델 7개, 3회씩 (2026-12-21)

이 글을 쓰고 열흘 뒤 Augur 1.5.2로 다시 쟀습니다. 문제 42개와 데이터는 그대로이고, 모델을 7개로 늘려
모델마다 3회씩 돌렸습니다.

| 모델 | 정답 (3회) | 평균 | 1회 비용 |
|---|---|---|---|
| Claude Opus 5.5 | 38 / 38 / 38 | 38.0 | $0.147 |
| GPT-4o-mini | 38 / 37 / 37 | 37.3 | $0.0024 |
| GPT-6 Luna | 37 / 36 / 36 | 36.3 | $0.0030 |
| Llama 3.3 70B (Workers AI) | 36 / 36 / 36 | 36.0 | $0.0063 |
| Claude Sonnet 5.5 | 36 / 36 / 35 | 35.7 | $0.076 |
| GPT-6.2 Sol | 36 / 35 / 36 | 35.7 | $0.038 |
| GPT-6.1 Terra | 35 / 34 / 34 | 34.3 | $0.021 |

- 처음 글의 "61배"는 틀린 숫자였습니다. 게이트웨이 로그는 GPT-4o-mini 비용을 OpenAI의 Batch 단가로
  계산해서 실제의 절반으로 보여 줬습니다. 이 호출은 Batch가 아닌 일반 요청이라 표준 단가로 다시 계산하면
  Sonnet과의 차이는 약 31배입니다. 제목과 본문의 숫자를 고쳤습니다. 61배는 Opus와의 차이에 가깝습니다.
- GPT-4o-mini의 38개는 3회 중 최고치였고 평균은 37.3개입니다. 그래도 3회 모두 Sonnet보다 많이 맞혔습니다.
- 점수 1위는 3회 모두 38개를 맞힌 Opus였습니다. 다만 cust_12와 cust_021 문제는 고객 이름을 찾지 않고
  `customer_id = 12`, `= 21`로 추측해서 맞혔습니다. 추측으로 맞힌 답을 빼면 GPT-4o-mini가 36.7개로 가장
  높습니다. cust_5는 7개 모델 모두 틀렸습니다.
- OpenAI의 더 큰 모델인 Sol과 Terra는 GPT-4o-mini보다 적게 맞혔습니다. "키보드 판매량"처럼 조건이 없는
  질문에 `status = 'paid'`를 붙이는 일이 많았습니다. 아래에서 다루는 "매출" 정의 문제와 같은 종류입니다.

케이스별 결과와 비용 계산은 [측정 기록](https://github.com/Meerkatia/de-arsenal/blob/main/docs/plans/2026-12-21-augur-eval-v152.md)에 있습니다. 아래 본문은 처음 측정(모델당 1회) 기준입니다.

## 측정 방법

평가는 [DE Arsenal](https://github.com/Meerkatia/de-arsenal)의 text-to-SQL 도구인 Augur로 했습니다.
데이터는 주문 400행, 고객 40행, 상품 7행짜리 가상 쇼핑몰입니다. 문제 42개는 테이블 하나를 세는
것부터 JOIN, 월별 집계, 답이 없는 함정 질문까지 다섯 단계로 나뉩니다.

모델은 질문과 관련 테이블 3개의 스키마를 받아 SQL 하나를 씁니다. Augur가 그 SQL을 실행하고, 정답
SQL의 실행 결과와 행과 컬럼이 같으면 정답으로 칩니다. 스키마로 답할 수 없는 질문에는
`SELECT 'UNANSWERABLE'`을 쓰라고 시스템 프롬프트에 적어 두었습니다.

호출 130건은 모두 Cloudflare AI Gateway를 거쳤고 캐시는 껐습니다. 위 표의 비용은 게이트웨이
로그에서 읽은 값입니다. GPT-4o-mini만은 게이트웨이가 Batch 단가로 계산해 절반($0.00124)으로
나와서, OpenAI 표준 단가로 다시 계산한 값을 적었습니다(2026-12-21 수정). 모델마다 한 번씩만 돌렸습니다.

## Sonnet이 틀린 7개

| 질문 | Sonnet의 답 | 채점 |
|---|---|---|
| software 카테고리 상품은? | 이름 외에 ID, 카테고리, 가격도 출력 | 컬럼 수가 달라 오답 |
| paid 주문이 가장 많은 도시는? | 도시와 주문 건수를 함께 출력 | 컬럼 수가 달라 오답 |
| 상품 카테고리별 매출 | paid 주문만 합산 | 정답 SQL은 전체 주문을 합산 |
| COMPLETED 주문은 몇 건? | 답할 수 없음 | 정답은 `paid`로 읽고 센 값 |
| 고객 cust_5의 도시는? | 답할 수 없음 | 정답은 `cust_005`를 조회한 값 |
| 고객 cust_12의 주문 수는? | 답할 수 없음 | 정답은 `cust_012`를 조회한 값 |
| 고객 cust_021의 총 구매액은? | 답할 수 없음 | 정답은 이름으로 조회한 값 |

위 3개는 틀렸다고 하기 어렵습니다. 도시를 물었을 때 건수를 같이 보여 준 답을 사람이 채점했다면
정답으로 쳤을 것입니다. "매출"에 paid 주문만 넣은 것도 제가 정답 SQL에 그렇게 적지 않았을 뿐,
회사에 따라서는 그쪽이 맞는 정의입니다.

아래 4개는 거절입니다. 데이터에 `COMPLETED`라는 상태 값은 없고, 고객 이름은 프롬프트에 예시 값이
들어가지 않습니다. Sonnet은 확인할 수 없는 값을 추측하지 않고 답할 수 없다고 했습니다. 다만
"cust_030이라는 이름의 고객" 문제에는 답했으니 거절 기준이 일정하지는 않았습니다.

## 싼 모델이 맞힌 방법

같은 문제에서 다른 두 모델이 한 일입니다.

- GPT-4o-mini는 `COMPLETED`를 `paid`로 읽었고, 이것이 정답 SQL과 같았습니다. Llama는 `paid`와
  `refunded`를 합쳐서 틀렸습니다.
- cust_12 문제에서 Llama는 `'cust_12'`를 그대로 조회했습니다. 그런 고객은 없어서 0건이 나왔고
  오답입니다.
- cust_021 문제에서 GPT-4o-mini는 고객 테이블을 보지 않고 `customer_id = 21`이라고 넘겨짚었고,
  paid 필터도 붙였습니다. 오답입니다.

GPT-4o-mini의 38점에는 추측이 맞아떨어진 문제가 들어 있습니다. 같은 추측이 다른 문제에서는
틀렸습니다. 제 채점기는 "모르겠다"와 "틀린 숫자"를 똑같이 0점으로 처리합니다. 실제 업무에서는
다릅니다. 답할 수 없다는 답은 사람이 다시 묻게 만들고, 그럴듯한 틀린 숫자는 보고서에 들어갑니다.

세 모델 모두 답이 없는 질문 3개(배송비, 직원별 환불, 주문 삭제)는 3개 다 거절했습니다.

## 셋 다 틀린 문제는 제 설정 탓이었습니다

세 모델이 모두 틀린 문제는 "고객 cust_5의 도시는?" 하나입니다. 실제 값은 `cust_005`입니다.

Augur는 범주형 컬럼의 예시 값을 프롬프트에 넣습니다. 주문 상태가 `paid`, `refunded`라는 것은
모델이 압니다. 고객 이름 컬럼은 개인 정보로 분류되어 예시 값이 빠집니다. 그래서 어느 모델도 이름에
0이 채워져 있다는 것을 알 방법이 없었습니다.

개인 정보를 모델에 보내지 않기로 한 설정이 정확도를 깎은 경우입니다. 설정을 되돌릴 생각은
없습니다. 대신 이 문제는 모델의 실수로 세지 말아야 하고, 이름 형식만 알려 주는 방법(예:
`cust_NNN`)을 넣어야 합니다.

## 점수표가 숨긴 설정 차이

- OpenAI와 Workers AI 모델은 temperature 0으로 돌았습니다. Claude 5 계열은 이 파라미터를 받지
  않아서 Sonnet만 기본값으로 돌았습니다.
- GPT-4o-mini는 4문제에서 SQL이 실행 오류를 냈고, Augur가 오류 메시지를 주고 한 번 고치게
  했습니다. 요청이 46건인 이유입니다. Sonnet과 Llama는 42건으로 끝났습니다.
- Sonnet은 출력 토큰을 4,039개 썼고 GPT-4o-mini는 1,302개 썼습니다. 약 3배입니다.
- 응답 시간 중앙값은 Llama 1.2초, Sonnet 1.3초, GPT-4o-mini 1.6초로 비슷했습니다.
- 모델마다 한 번 돌린 결과입니다. 35와 38의 차이는 다시 돌리면 바뀔 수 있습니다.

## 제가 가져간 것

이 정도 난이도의 text-to-SQL에는 가장 싼 모델로 충분했습니다. 테이블 3개에 문제 42개짜리 작업에서
31배 비용을 낼 이유를 찾지 못했습니다. 지금 Augur의 기본 모델을 고른다면 GPT-4o-mini나 Workers AI의
Llama를 고르겠습니다.

"비싼 모델이 더 못한다"는 결론은 내지 않습니다. Sonnet의 오답 7개 중 3개는 채점 기준의 문제였고
4개는 추측을 거절한 것이었습니다. 추측이 틀렸을 때 비용이 큰 작업이라면 저는 거절하는 모델을
고르겠습니다.

평가를 돌리면 점수보다 오답 목록을 먼저 봅니다. 이번에는 오답 17개에서 채점기를 고칠 곳 두 군데와
제 설정이 만든 문제 하나를 찾았습니다. 모델을 바꿔서는 고쳐지지 않는 것들입니다.

비용은 대부분 제가 계산하지 않았습니다. 다만 GPT-4o-mini처럼 게이트웨이의 단가가 실제 요금과 다를 수
있어서, 공급자 가격표와 한 번은 맞춰 보는 편이 좋습니다. 호출을 Cloudflare AI Gateway로 보내면 로그에 모델별 비용과 지연
시간이 남고, `augur scorecard`가 그 로그를 평가 결과와 합칩니다. 게이트웨이 설정은
[Augur README](https://github.com/Meerkatia/de-arsenal/tree/main/packages/augur)에 있습니다.

```bash
pip install de-augur
augur eval eval/cases.yaml --provider anthropic  --run-id claude
augur eval eval/cases.yaml --provider openai     --run-id gpt
augur eval eval/cases.yaml --provider workers-ai --run-id llama
augur scorecard claude
```

문제 42개는 [cases.yaml](https://github.com/Meerkatia/de-arsenal/blob/main/packages/augur/eval/cases.yaml)에
있습니다. 자기 스키마와 질문으로 바꿔서 돌려 보면 다른 순위가 나올 수 있습니다.

## 한계

- 문제 42개, 모델당 1회입니다(위 추가 측정은 3회씩입니다). 순위를 일반화할 크기가 아닙니다.
- 데이터는 테이블 3개짜리 가상 쇼핑몰입니다. 테이블이 수백 개인 웨어하우스에서는 결과가 다를 수
  있습니다.
- 정답 SQL은 제가 썼습니다. "매출"이나 월 표기처럼 정답이 하나로 정해지지 않는 문제가 섞여
  있습니다.
- 프롬프트는 세 모델에 같은 것을 썼고, 모델별로 다듬지 않았습니다.

_English: [The model that cost 31 times more got more answers wrong. I read all 17 misses](/projects/de-arsenal/blog/cheapest-model-won-text-to-sql/)_
