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
enum State { MENU, PREP, WAVE, VICTORY, DEFEAT }   # 시작 전 / 준비 시간 / 웨이브 진행 / 승리 / 패배

const CONFIG: GameConfig = preload("res://data/game_config.tres")   # 8번 참고

var state: State = State.MENU     # 게임이 시작되기 전엔 MENU (타이머가 흐르지 않음)
var wave_number: int = 1          # 현재(또는 곧 시작할) 웨이브, 1부터 시작
var prep_time_left: float = 0.0   # 준비 시간 남은 초 (HUD가 읽음)

func start_game() -> void         # 새 게임 시작: reset() 후 PREP로. main 씬이 준비된 뒤 호출
func reset() -> void              # 상태·웨이브 번호·타이머를 처음 값으로 (Economy.reset()도 호출)
func start_wave() -> void         # 준비 시간이 끝나거나 '웨이브 시작' 버튼을 누르면 호출
func is_state(s: State) -> bool
```

상태 흐름:
```
MENU ──start_game()──▶ PREP ──(시간 종료 / 시작 버튼)──▶ WAVE ──(적 전멸)──▶ wave_number < 5 ? PREP : VICTORY
                        PREP / WAVE ──(기지 파괴)──▶ DEFEAT
VICTORY, DEFEAT 는 최종 상태: start_game()으로 새로 시작하기 전까지 바뀌지 않는다.
```
- **상태를 바꾸는 건 GameManager만** 한다. 다른 코드는 `GameManager.state`를 읽기만 하거나 시그널을 듣는다.
- 건설은 `PREP`일 때만, 유닛 소환·스킬은 `WAVE`일 때만 가능하다.
- 시그널 처리 조건 (늦게 도착한 시그널로 승패가 뒤집히지 않게):
  - `all_enemies_defeated` → **`WAVE`일 때만** 처리
  - `base_destroyed` → **`PREP` / `WAVE`일 때만** 처리
  - `game_over`는 한 판에 **한 번만** emit

### 게임 시작과 다시하기
autoload는 씬보다 먼저 만들어지고, 씬을 다시 불러와도 **값이 초기화되지 않는다.** 그래서 시작 시점을 직접 정한다.
1. `main.tscn` 루트의 `scripts/main.gd`가 `_ready()`에서 `GameManager.start_game()`을 호출한다.
   (부모의 `_ready`는 자식들이 모두 준비된 뒤 실행되므로, 이 시점엔 HUD·건설 자리 등이 이미 시그널을 connect한 상태)
2. `start_game()`은 `reset()`(GameManager + Economy) → `PREP` → `prep_started(1)`, `gold_changed(시작 금화)` 순으로 emit.
3. 다시하기 = `get_tree().reload_current_scene()` → 1번이 다시 실행되며 초기화된다.
4. 시작 화면(3단계)은 `MENU` 상태에서 보여주고, 시작 버튼이 `main.tscn`으로 전환한다.

**듣는 쪽 규칙:** 시그널을 connect한 직후 **현재 값을 한 번 직접 읽어** 화면을 맞춘다. autoload의 값은 읽기는 자유, 쓰기는 함수로만.
```gdscript
func _ready() -> void:
    Events.gold_changed.connect(_on_gold_changed)
    _on_gold_changed(Economy.gold)   # 초기값 반영
```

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
- 값이 바뀌면 Economy가 `Events.gold_changed` 등을 emit 한다. HUD는 이 시그널을 듣고, 시작할 때 현재 값을 한 번 읽는다 (2번 "듣는 쪽 규칙").
- `reset()`: 모든 재화를 시작값으로 되돌린다. `GameManager.reset()`이 호출하므로 직접 부를 일은 거의 없다.
- 설정값은 `GameManager`와 같이 `const CONFIG: GameConfig = preload(...)` 로 읽는다.
- 살 수 있는지 미리 확인할 땐 `Economy.can_afford_gold(n) -> bool`.
- 마나·엘릭서는 `GameManager.state == WAVE` 일 때만 `_process`에서 충전된다.
- 웨이브 클리어 기본 보상은 Economy가 `Events.wave_cleared`를 듣고 직접 지급한다.

---

## 4. 공통 시그널 목록 — `Events`

`scripts/autoload/events.gd` 에 **선언만** 모아둔다. 새 시그널이 필요하면 이 표와 파일을 같은 PR에서 같이 수정한다.

> ⚠️ **단계 2 시그널은 2단계에서 선언한다.** 지금 `UnitData` 같은 아직 없는 클래스를 인자 타입으로 쓰면 `events.gd` 전체가 파싱 에러로 로드되지 않는다. 1단계 `events.gd`에는 단계가 `1`인 시그널만 넣는다.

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

func setup(max_value: int) -> void      # max와 current를 함께 설정 + health_changed emit
func set_max_health(new_max: int) -> void   # 업그레이드용: 늘어난 만큼 current도 더함 (줄면 current를 new_max 이하로)
func take_damage(amount: int) -> void   # 0 이하가 되면 died를 한 번만 emit
func heal(amount: int) -> void
func is_dead() -> bool
static func of(node: Node) -> Health    # node의 자식 "Health"를 찾아 반환, 없으면 null
```

규칙:
- 체력이 있는 개체는 **자식 노드 이름을 반드시 `Health`** 로 한다.
- **씬 루트 = 물리 몸체**: 영웅·적·유닛은 `CharacterBody2D`, 기지·건물은 `StaticBody2D`를 **루트**로 하고, 그룹과 `Health`를 **루트에** 둔다.
  공격 감지 `Area2D`의 `body_entered(body)`가 넘겨주는 `body`가 곧 루트라서 `Health.of(body)`가 바로 찾힌다.
  - ❌ `Node2D` 루트 아래에 `StaticBody2D`와 `Health`를 나란히 두기 → `Health.of(body)`가 null
  - ❌ 피격 범위를 `Area2D`로 만들기 → `body_entered`가 오지 않음 (`area_entered`만 옴)
- **`.tres` 체력은 부모가 `setup()`으로 넣는다.** Godot은 자식의 `_ready`를 부모보다 먼저 실행하므로, 부모 `_ready`에서 `max_health`만 바꾸면 current가 옛값으로 남는다.
  ```gdscript
  # 부모 (예: 적)
  @onready var health: Health = $Health
  func _ready() -> void:
      health.setup(data.max_health)
      health.died.connect(_on_died)
  ```
- 기지 업그레이드로 최대 체력이 오르면 `set_max_health(new_max)`: **늘어난 만큼 현재 체력도 회복**된다 (100/200 → 최대 300이면 200/300).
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
| 번호 | 비트값 | 이름 | 이 레이어에 있는 것 |
|---|---|---|---|
| 1 | 1 | `world` | 지면, 벽 |
| 2 | 2 | `allies` | 영웅, 아군 유닛, 메인 기지, 건물의 몸체(씬 루트) |
| 3 | 4 | `enemies` | 적의 몸체(씬 루트) |
| 4 | 8 | `build_slots` | 건설 자리의 클릭 영역 |

> ⚠️ **레이어 번호 ≠ mask 값.** `collision_mask = 3`은 "3번 레이어"가 아니라 비트 1+2(world+allies)라는 뜻이다.
> 코드에서는 **번호로 켜는 함수**를 쓴다: `set_collision_mask_value(3, true)` / `set_collision_layer_value(2, true)`.
> 인스펙터에서는 Collision → Layer/Mask의 번호 칸을 체크하면 된다. 숫자를 직접 대입해야 하면 비트값 열을 쓴다.

- 몸체끼리 밀어내지 않는다: 캐릭터 몸체의 **mask는 `world`(1번)만** 켠다.
- 사거리 감지용 `Area2D`: 아군 공격(영웅·방어탑·유닛)은 mask **3번**(`enemies`), 적 공격은 mask **2번**(`allies`).
  감지용 `Area2D` 자신의 layer는 모두 끈다 (다른 감지에 잡히지 않게).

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
# 쓰는 쪽 (씬)
@export var data: EnemyData   # 인스펙터에서 .tres 지정
```
- 밸런스 조정은 `.tres`만 고치면 되고, 코드 충돌이 줄어든다.
- **예외 — autoload(`GameManager`, `Economy`)**: `.gd` 파일로 등록한 autoload는 인스펙터에서 값을 지정할 씬이 없어서 `@export`가 항상 null이다. 대신 상수로 불러온다:
  ```gdscript
  const CONFIG: GameConfig = preload("res://data/game_config.tres")
  ```

---

## 9. `main.tscn` 규칙

```
Main (Node2D, scripts/main.gd: _ready에서 GameManager.start_game())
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
- [ ] 체력은 `Health` 노드(루트에, `setup()`으로 초기화), 구분은 그룹 + 충돌 레이어 규약을 따랐다
- [ ] 시그널을 connect한 쪽은 초기값을 한 번 읽는다
- [ ] `godot_console --headless --path . --quit` 에러 없음
