extends Node
## 공통 시그널 버스 (autoload 이름: Events)
##
## 진오·세진 코드가 서로를 직접 찾지 않고 통신하기 위한 "방송국"이다.
## 여기에는 시그널 선언만 두고 로직은 넣지 않는다.
## 시그널을 추가·변경할 때는 docs/architecture.md 4번 표도 같은 PR에서 함께 고친다.
##
## 사용 예)
##   Events.enemy_killed.emit(self, data.xp_reward)   # 보내기
##   Events.gold_changed.connect(_on_gold_changed)    # 듣기
##
## 2단계 시그널(mana_changed, elixir_changed, xp_changed, leveled_up, unit_unlocked)은
## 해당 클래스(UnitData 등)가 생기는 2단계에서 추가한다. 지금 넣으면 파싱 에러가 난다.

# 이 파일은 선언만 하고 emit은 다른 스크립트가 하므로 "사용 안 한 시그널" 경고를 끈다.
@warning_ignore_start("unused_signal")

# ── 게임 상태 (emit: GameManager) ───────────────────────────────

## 상태가 바뀔 때. new_state는 GameManager.State 값.
signal game_state_changed(new_state: int)

## 준비 시간이 시작될 때. 건설 자리가 건설을 켠다.
signal prep_started(wave_number: int)

## 웨이브가 시작될 때. WaveSpawner가 스폰을 시작하고, 건설 자리가 건설을 끈다.
signal wave_started(wave_number: int)

## 웨이브를 막았을 때. Economy(보상), 금화 건물이 듣는다.
signal wave_cleared(wave_number: int)

## 승패가 정해졌을 때. 한 판에 한 번만 emit된다.
signal game_over(is_victory: bool)

# ── 전투 (emit: 세진 담당 씬) ────────────────────────────────────

## WaveSpawner: 이번 웨이브 적을 모두 스폰했고 전부 죽었을 때. GameManager가 WAVE일 때만 처리.
signal all_enemies_defeated

## 적이 죽을 때 (적 자신이 emit). WaveSpawner(남은 수), Economy(경험치)가 듣는다.
signal enemy_killed(enemy: Node2D, xp_reward: int)

# ── 기지·건설·재화 (emit: 진오 담당) ─────────────────────────────

## 메인 기지 체력이 0이 됐을 때. GameManager가 PREP/WAVE일 때만 DEFEAT로 바꾼다.
signal base_destroyed

## 금화가 바뀔 때 (Economy). 듣는 쪽은 connect 후 Economy.gold를 한 번 읽어 초기값을 맞춘다.
signal gold_changed(gold: int)

## 건설 자리에 건물이 지어졌을 때.
signal building_built(building: Node2D)

@warning_ignore_restore("unused_signal")
