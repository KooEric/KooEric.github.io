# KooEric

[Portfolio and writing](https://kooeric.github.io/) · [포트폴리오와 기술 글](https://kooeric.github.io/ko/) · [Meerkatia](https://kooeric.github.io/meerkatia/)

Software Engineer · Creator of [Meerkatia](https://meerkatia.github.io/).

[English](https://kooeric.github.io/) · [한국어](https://kooeric.github.io/ko/) · [Daily sales demo / 주문 데이터 데모](_demo/README.md)

## Claude Code

Register once in Claude Code, then choose any install line.
Claude Code 대화창에서 한 번 등록한 뒤 필요한 도구만 설치하세요.

```text
/plugin marketplace add Meerkatia/skills
```

```text
/plugin install arche@meerkatia
/plugin install fons@meerkatia
/plugin install de-arsenal@meerkatia
/plugin install guardmeerkat@meerkatia
```

| Tool | Start here | Requirements |
| --- | --- | --- |
| [arche](https://github.com/Meerkatia/arche) | Map a codebase · 코드 구조 분석 | Python 3.9+ |
| [fons](https://github.com/Meerkatia/fons#install) | Query files and databases · 데이터 조회 | fons CLI |
| [DE Arsenal](https://github.com/Meerkatia/de-arsenal#install) | Run and check a pipeline · 파이프라인 검증 | Python 3.11+, arsenal CLI |
| [Guardmeerkat](https://github.com/Meerkatia/guardmeerkat) | Review an app or a skill · 출시 전 점검 | Python 3, includes skill monitoring hooks |

The legacy @kooeric marketplace pins upstream commits in [marketplace.json](.claude-plugin/marketplace.json).
Review a new SHA and run `claude plugin validate .claude-plugin/marketplace.json` before updating a pin.
The blog uses GitHub Pages and Jekyll. Edit `_data/projects.yml` for the shared bilingual catalog.
