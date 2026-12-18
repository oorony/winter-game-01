# 설계 규약 (Architecture)

진오와 세진이 **각자 Claude Code로 따로 개발해도 코드가 문제없이 합쳐지도록** 정한 약속입니다.
작업 전에 이 문서를 읽고, 규약을 바꾸고 싶으면 **먼저 PR로 이 문서를 수정**한 뒤 코드를 바꿉니다.

> 용어 짧게
> - **autoload**: 게임 시작 시 자동으로 만들어져 어디서나 이름으로 부를 수 있는 전역 노드 (예: `GameManager.start_wave()`)
> - **시그널(signal)**: "이런 일이 일어났다"는 방송. 보내는 쪽(emit)은 누가 듣는지 몰라도 되고, 듣는 쪽(connect)만 연결하면 된다.
> - **Resource(.tres)**: 숫자 데이터를 담는 파일. 에디터 인스펙터에서 값을 바꿀 수 있다.

---

## 1. 전체 구조 한눈에 보기

```
            ┌──────────── Events (시그널 방송국) ────────────┐
            │                                               │
 GameManager ── 상태·웨이브 번호        Economy ── 금화·마나·엘릭서·경험치
            │                                               │
   진오: 기지·건물·HUD  ◀── 시그널만 주고받음 ──▶  세진: 영웅·적·유닛·스포너
```

- 서로의 노드를 직접 찾지 않는다. **전역 상태는 autoload로, 사건은 `Events` 시그널로** 주고받는다.
- 각 씬은 자기 일만 하고, 외부에 알릴 일은 `Events.xxx.emit(...)` 로 방송한다.

### autoload 목록 (`project.godot`에 이 순서로 등록)
| 이름 | 파일 | 소유 | 하는 일 |
|---|---|---|---|
| `Events` | `scripts/autoload/events.gd` | **공동** | 공통 시그널 선언만 있음 (로직 없음) |
| `GameManager` | `scripts/autoload/game_manager.gd` | 진오 | 게임 상태, 웨이브 번호, 준비 시간, 승패 판정 |
| `Economy` | `scripts/autoload/economy.gd` | 진오 | 금화·마나·엘릭서·경험치 보유량과 증감 |

---

## 2. 게임 상태 관리 — `GameManager`

```gdscript
enum State { PREP, WAVE, VICTORY, DEFEAT }   # 준비 시간 / 웨이브 진행 / 승리 / 패배

var state: State = State.PREP
var wave_number: int = 1          # 현재(또는 곧 시작할) 웨이브, 1부터 시작
var prep_time_left: float = 0.0   # 준비 시간 남은 초 (HUD가 읽음)

func start_wave() -> void         # 준비 시간이 끝나거나 '웨이브 시작' 버튼을 누르면 호출
func is_state(s: State) -> bool
```

상태 흐름:
```
PREP ──(시간 종료 / 시작 버튼)──▶ WAVE ──(적 전멸)──▶ wave_number < 5 ? PREP : VICTORY
  모든 상태 ──(기지 파괴)──▶ DEFEAT
```
- **상태를 바꾸는 건 GameManager만** 한다. 다른 코드는 `GameManager.state`를 읽기만 하거나 시그널을 듣는다.
- 건설은 `PREP`일 때만, 유닛 소환·스킬은 `WAVE`일 때만 가능하다.

---

## 3. 재화 관리 — `Economy`

| 재화 | 변수 | 더하기 | 쓰기 (부족하면 `false`, 차감 안 함) | 단계 |
|---|---|---|---|---|
| 금화 | `gold: int` | `add_gold(n)` | `spend_gold(n) -> bool` | 1단계 |
| 마나 | `mana: float`, `max_mana` | 전투 중 자동 충전 | `spend_mana(n) -> bool` | 2단계 |
| 엘릭서 | `elixir: float`, `max_elixir` | 전투 중 자동 충전 | `spend_elixir(n) -> bool` | 2단계 |
| 경험치 | `xp: int`, `level: int` | `add_xp(n)` (레벨업 자동 처리) | — | 2단계 |

규칙:
- **값은 함수로만 바꾼다.** 밖에서 `Economy.gold = 100` 처럼 직접 대입하지 않는다.
- 값이 바뀌면 Economy가 `Events.gold_changed` 등을 emit 한다. HUD는 이 시그널만 듣는다.
- 살 수 있는지 미리 확인할 땐 `Economy.can_afford_gold(n) -> bool`.
- 마나·엘릭서는 `GameManager.state == WAVE` 일 때만 `_process`에서 충전된다.
- 웨이브 클리어 기본 보상은 Economy가 `Events.wave_cleared`를 듣고 직접 지급한다.

---

## 4. 공통 시그널 목록 — `Events`

`scripts/autoload/events.gd` 에 **선언만** 모아둔다. 새 시그널이 필요하면 이 표와 파일을 같은 PR에서 같이 수정한다.

| 시그널 | 인자 | emit (보내는 쪽) | connect (듣는 쪽) | 단계 |
|---|---|---|---|---|
| `game_state_changed` | `new_state: int` | GameManager | HUD, Economy, 건설 자리 | 1 |
| `prep_started` | `wave_number: int` | GameManager | HUD, 건설 자리(건설 켜기) | 1 |
| `wave_started` | `wave_number: int` | GameManager | WaveSpawner, HUD, 건설 자리(건설 끄기) | 1 |
| `all_enemies_defeated` | — | WaveSpawner | GameManager | 1 |
| `wave_cleared` | `wave_number: int` | GameManager | Economy(보상), 금화 건물, HUD | 1 |
| `enemy_killed` | `enemy: Node2D, xp_reward: int` | 적(Enemy) | WaveSpawner(남은 수), Economy(경험치) | 1 |
| `base_destroyed` | — | 메인 기지 | GameManager(→ DEFEAT) | 1 |
| `game_over` | `is_victory: bool` | GameManager | HUD / 결과 화면 | 1 |
| `gold_changed` | `gold: int` | Economy | HUD, 건설 자리(살 수 있는지 표시) | 1 |
| `building_built` | `building: Node2D` | 건설 자리 | (2단계: 유닛 해금 UI) | 1 |
| `mana_changed` | `current: float, max_value: float` | Economy | HUD | 2 |
| `elixir_changed` | `current: float, max_value: float` | Economy | HUD, 소환 버튼 | 2 |
| `xp_changed` | `xp: int, xp_to_next: int` | Economy | HUD | 2 |
| `leveled_up` | `level: int` | Economy | 증강 선택 UI | 2 |
| `unit_unlocked` | `unit_data: UnitData` | 소환 건물 | 소환 버튼 UI | 2 |

```gdscript
# 예) 적이 죽을 때 (세진)
Events.enemy_killed.emit(self, data.xp_reward)

# 예) HUD가 금화 표시 (진오)
func _ready() -> void:
    Events.gold_changed.connect(_on_gold_changed)
```

---

## 5. 공통 체력 컴포넌트 — `Health`

기지, 건물, 영웅, 적, 유닛이 **모두 같은 `Health` 노드**를 자식으로 붙여 쓴다. (파일: `scripts/combat/health.gd`, 소유: 세진)

```gdscript
class_name Health extends Node

signal health_changed(current: int, max_value: int)
signal died

@export var max_health: int = 100
var current: int

func take_damage(amount: int) -> void   # 0 이하가 되면 died를 한 번만 emit
func heal(amount: int) -> void
func is_dead() -> bool
static func of(node: Node) -> Health    # node의 자식 "Health"를 찾아 반환, 없으면 null
```

규칙:
- 체력이 있는 개체는 **자식 노드 이름을 반드시 `Health`** 로 한다.
- 공격하는 쪽은 상대 종류를 몰라도 된다: `Health.of(target).take_damage(10)` (null 체크 필수)
- 죽었을 때 할 일(삭제, `enemy_killed` emit, `base_destroyed` emit 등)은 **부모가 `died`를 connect해서** 처리한다. Health는 아무것도 지우지 않는다.

---

## 6. 아군 / 적 구분

**그룹**으로 "누구인지" 판단하고, **충돌 레이어**로 "누구를 감지할지" 정한다. 둘 다 지킨다.

### 그룹
| 그룹 이름 | 넣는 대상 |
|---|---|
| `allies` | 영웅, 아군 유닛, 메인 기지, 모든 건물 |
| `enemies` | 모든 적 |
| `hero` | 영웅 |
| `base` | 메인 기지 |
| `buildings` | 건물 (메인 기지 제외) |

### 충돌 레이어 (Project Settings → Layer Names → 2D Physics 에 이름 등록)
| 번호 | 이름 | 이 레이어에 있는 것 |
|---|---|---|
| 1 | `world` | 지면, 벽 |
| 2 | `allies` | 영웅, 아군 유닛, 메인 기지, 건물의 몸체(피격 범위) |
| 3 | `enemies` | 적의 몸체(피격 범위) |
| 4 | `build_slots` | 건설 자리의 클릭 영역 |

- 몸체끼리 밀어내지 않는다: 캐릭터 몸체의 **mask는 `world`(1)만** 켠다.
- 사거리 감지용 `Area2D`: 아군 공격(영웅·방어탑·유닛)은 mask = `enemies`(3), 적 공격은 mask = `allies`(2).

---

## 7. 씬·폴더 배치와 소유권

**남의 폴더 파일은 수정하지 않는다.** 꼭 필요하면 이슈/메시지로 먼저 말하고, 소유자가 고친다.

| 경로 | 내용 | 소유 |
|---|---|---|
| `scenes/main.tscn` | 스테이지 (각자 씬을 인스턴스로 배치) | **공동** (아래 규칙) |
| `project.godot` | autoload, 입력, 레이어 이름 | **공동** (변경 시 PR에 명시) |
| `scripts/autoload/events.gd` | 공통 시그널 | **공동** |
| `scripts/autoload/game_manager.gd`, `economy.gd` | 상태, 재화 | 진오 |
| `scenes/base/`, `scripts/base/` | 메인 기지, 전장 지면·카메라 | 진오 |
| `scenes/buildings/`, `scripts/buildings/` | 건설 자리, 방어탑, 금화 건물, 소환 건물 | 진오 |
| `ui/` | HUD, 버튼, 결과 화면 등 UI 씬·스크립트 | 진오 |
| `scenes/hero/`, `scripts/hero/` | 영웅, 스킬 | 세진 |
| `scenes/enemies/`, `scripts/enemies/` | 적, 웨이브 스포너 | 세진 |
| `scenes/units/`, `scripts/units/` | 아군 유닛 | 세진 |
| `scenes/combat/`, `scripts/combat/` | Health, 투사체, 공통 전투 코드 | 세진 |
| `scripts/data/` | Resource 클래스 정의 (아래 8번) | 만든 사람 |
| `data/` | `.tres` 숫자 데이터 | 해당 기능 소유자 |
| `assets/` | 그림, 소리 | 공동 (하위 폴더를 기능별로 나눔) |

- 씬과 스크립트는 같은 이름: `scenes/hero/hero.tscn` ↔ `scripts/hero/hero.gd`
- 새로 생기는 개체(적, 유닛, 투사체)는 스포너 등에 `@export var container: Node2D` 로 넣을 부모를 받아 그 아래에 `add_child` 한다.

### 입력 액션 이름 (키 배치는 미정, 이름만 고정)
`move_left`, `move_right`, `skill_1`, `skill_2`, `skill_3` — 코드에서는 이 이름만 쓴다. (`Input.is_action_pressed("move_left")`)

---

## 8. 숫자 데이터는 한 곳에

체력, 공격력, 비용, 보상, 웨이브 구성 같은 **숫자는 코드에 직접 쓰지 않는다.**
`Resource` 클래스를 만들고 `.tres` 파일에 값을 넣어, `@export`로 연결한다.

| Resource 클래스 | 파일 위치 | 내용 (예) | 소유 |
|---|---|---|---|
| `GameConfig` | `data/game_config.tres` | 총 웨이브 수(5), 준비 시간, 시작 금화, 웨이브 클리어 금화 | 진오 |
| `BuildingData` | `data/buildings/*.tres` | 이름, 비용, 체력, 업그레이드 비용, 공격력·사거리·공속, 금화 생산량 | 진오 |
| `HeroData` | `data/hero/hero.tres` | 체력, 이동 속도, 공격력, 사거리, 공속 | 세진 |
| `EnemyData` | `data/enemies/*.tres` | 체력, 속도, 공격력, 사거리, 공속, `xp_reward` | 세진 |
| `WaveData` | `data/waves/wave_01.tres` ~ `wave_05.tres` | 등장할 적 종류·수·간격 | 세진 |
| `UnitData` | `data/units/*.tres` (2단계) | 체력, 공격력, 엘릭서 비용 | 세진 |

```gdscript
# scripts/data/enemy_data.gd
class_name EnemyData extends Resource
@export var max_health: int = 30
@export var move_speed: float = 60.0
@export var attack_damage: int = 5
@export var xp_reward: int = 1
```
```gdscript
# 쓰는 쪽
@export var data: EnemyData   # 인스펙터에서 .tres 지정
```
- 밸런스 조정은 `.tres`만 고치면 되고, 코드 충돌이 줄어든다.

---

## 9. `main.tscn` 규칙

```
Main (Node2D)
├─ Battlefield   (진오: 지면·배경·카메라)
├─ MainBase      (진오)
├─ BuildSlots    (진오: 건설 자리들)
├─ Hero          (세진)
├─ WaveSpawner   (세진)
├─ Enemies       (빈 Node2D: 적이 생성되는 곳)
├─ Units         (빈 Node2D: 아군 유닛이 생성되는 곳)
└─ HUD           (진오: CanvasLayer)
```
- `main.tscn`에는 **각자 만든 씬을 인스턴스로만 추가**한다. 노드 세부 내용은 각자 씬 안에서 고친다.
- 인스턴스끼리 연결이 필요하면 `main.tscn`에서 `@export` 칸에 드래그로 지정한다 (예: WaveSpawner의 `container` = `Enemies`).
- **`main.tscn`을 수정한 PR은 본문에 "main.tscn 변경: ○○ 추가"를 꼭 적는다.**
- 두 사람이 동시에 `main.tscn`을 고치지 않도록, 고치기 전에 상대에게 한마디 한다. 충돌 나면 한 명 것만 받고 다른 쪽이 에디터에서 다시 추가한다.

---

## 10. 체크리스트 (PR 올리기 전)
- [ ] 남의 폴더 파일을 건드리지 않았다 (공동 파일은 PR에 적었다)
- [ ] 숫자를 코드에 직접 쓰지 않았다
- [ ] 다른 시스템과는 `Events` 시그널 / autoload로만 통신한다
- [ ] 체력은 `Health` 노드, 구분은 그룹 + 충돌 레이어 규약을 따랐다
- [ ] `godot_console --headless --path . --quit` 에러 없음
