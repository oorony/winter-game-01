# CLAUDE.md

## 프로젝트 개요
- 엔진: **Godot 4.8 (Standard, GDScript)** — .NET/C# 사용 안 함
- 장르: 2D 게임 (제목 TBD, 기획은 `planning.md`)
- 팀: 2인 협업 — 송진오(@oorony), 세진(@sejin4975-ctrl). 각자 Claude Code로 개발, GitHub PR로 합침
- 렌더러: GL Compatibility (웹 빌드 대비), 창 크기 1280x720
- 메인 씬: `res://scenes/main.tscn`

> **작업 전 [docs/architecture.md](docs/architecture.md)를 읽고 따를 것.** (autoload, 공통 시그널, Health, 그룹·레이어, 폴더 소유권, 데이터 규약)

## Godot 실행 / 에러 확인
- 실행 파일: `C:\tools\godot\godot.exe` (콘솔 출력용: `C:\tools\godot\godot_console.exe`)
- PATH에 없으면 전체 경로로 실행할 것.

```powershell
# 0) pull·브랜치 전환 후 먼저 실행: 리소스 임포트 + class_name 캐시 갱신
#    (안 하면 새로 생긴 class_name을 못 찾아 "Could not find type" 가짜 에러가 남)
godot_console --headless --path . --import

# 프로젝트가 에러 없이 열리는지 확인 (코드 수정 후 항상 실행)
godot_console --headless --path . --quit

# 메인 씬을 몇 프레임 실행해 런타임 에러 확인
godot_console --headless --path . --quit-after 120

# 에디터로 열기
godot --path . -e
```
- 출력에 `ERROR` / `SCRIPT ERROR` 가 있으면 고친 뒤 커밋한다.

## 폴더 구조
| 경로 | 용도 |
|---|---|
| `scenes/` | `.tscn` 씬 파일 (main.tscn 등) |
| `scripts/` | `.gd` 스크립트 (씬과 같은 이름 권장: `player.tscn` ↔ `player.gd`) |
| `assets/art/` | 이미지, 스프라이트, 타일셋 |
| `assets/audio/` | 효과음, BGM |
| `ui/` | UI 씬과 스크립트 (HUD, 메뉴) |
| `data/` | 숫자 데이터 `.tres` (체력, 비용, 웨이브 구성) |
| `docs/` | 설계 문서 (`architecture.md`) |
| `.github/` | 이슈/PR 템플릿 |

- `scenes/`, `scripts/` 아래는 기능별 하위 폴더(`base/`, `hero/` 등)로 나누고, 폴더마다 소유자가 정해져 있다 → `docs/architecture.md` 7번

## GDScript 스타일
- **정적 타입** 사용: `var speed: float = 200.0`, `func take_damage(amount: int) -> void:`
- 이름: 변수·함수·파일은 `snake_case`, 클래스/노드 타입은 `PascalCase`, 상수는 `UPPER_SNAKE_CASE`
- 노드 경로 하드코딩(`get_node("../../Player")`) 대신 **`@export` 변수와 시그널**을 우선 사용
- 자식 노드 참조는 `@onready var sprite: Sprite2D = $Sprite2D` 정도까지만 허용
- 씬 간 통신은 시그널(`signal died`)로 하고, 부모가 자식을 연결한다

## 협업 규칙
1. **main에 직접 push 금지** (브랜치 보호로 막혀 있음)
2. 작업은 `feat/*`, `fix/*`, `docs/*` 브랜치에서 한다
3. 작업 시작 전 항상 `git switch main && git pull`
4. PR 본문에 `Closes #이슈번호` 를 적는다
5. **상대가 작업 중인 `.tscn` 파일은 수정하지 않는다** (씬 파일은 병합 충돌이 잘 나고 해결이 어려움). 필요하면 이슈/메시지로 먼저 조율
6. PR은 작게 — 기능 하나, 이슈 하나 단위
7. 리뷰 승인 1명 후 병합

## 기능 구현 후 설명
기능을 만든 뒤에는 **무엇을 만들었고, 왜 그렇게 짰는지** 3~5줄로 짧게 설명할 것
(노드 구성, 시그널/`@export` 선택 이유, 대안과 비교 등). 포트폴리오 설명용으로 PR 본문에도 넣는다.
