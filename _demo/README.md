# KooEric Tools · Daily sales

[한국어](#한국어) · [Install the tools](https://kooeric.github.io/#install)

Order 2 appears twice in the synthetic CSV from DE Arsenal. The report initially counts four orders and $176.49. After deduplication it counts three and $159.49, even after a rerun.

## Run locally

Use Bash on Linux or macOS, Python 3.11+, Git, [fons](https://github.com/KooEric/fons#install) and [DE Arsenal](https://github.com/KooEric/de-arsenal#install) on PATH. The script reads the arche and guardmeerkat plugin paths from the default Claude Code user installation. You can also pass both plugin roots explicitly as shown below. No model API key or real sales data is needed.

```bash
git clone --depth 1 https://github.com/KooEric/KooEric.github.io.git
cd KooEric.github.io
bash _demo/run.sh
```

Without Claude Code, use checkouts of the two projects:

```bash
bash _demo/run.sh /path/to/arche/plugins/arche /path/to/guardmeerkat
```

## 한국어

Linux 또는 macOS에서 Bash, Python 3.11 이상, Git, fons와 DE Arsenal CLI를 준비하세요. [설치 안내](https://kooeric.github.io/ko/#install)에서 arche와 Guardmeerkat을 Claude Code에 설치하고 위 명령을 실행하세요. 직접 내려받았다면 두 플러그인 경로를 인수로 넘겨도 됩니다.

샘플 CSV에 주문 2번이 두 번 들어 있습니다. 같은 SQL로 원본과 정리한 데이터를 비교하면 4행 176.49달러에서 3행 159.49달러로 줄어듭니다. 재실행 후에도 합계가 같아야 합니다. 첫 줄의 임시 폴더에서 아래 파일을 확인하세요. 보안 검사는 로컬 파일만 다룹니다.

| File | What to check / 확인할 내용 |
| --- | --- |
| map/report.html | arche · Python and SQL inventory / 보고서 소스와 SQL |
| before.csv | fons · 4 orders / 176.49 |
| after-1.csv, after-2.csv | DE Arsenal + fons · 3 orders / 159.49 |
| orders/index.html | Static report / 집계된 매출만 표시하는 페이지 |
| review.html | Guardmeerkat · local scanner findings / 정적 검사 결과 |

The script prints its temporary directory and keeps these outputs there. It registers only project-local sources. The scanner does not test a running service. Review any findings before sharing the report.
