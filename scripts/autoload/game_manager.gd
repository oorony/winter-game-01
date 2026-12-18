extends Node
## 게임 상태 관리 (autoload 이름: GameManager)
##
## 상태(시작 전 / 준비 시간 / 웨이브 / 승리 / 패배)와 웨이브 번호를 관리한다.
## 상태를 바꾸는 건 이 스크립트만 한다. 다른 코드는 state를 읽거나 Events 시그널을 듣는다.
## (docs/architecture.md 2번)

enum State { MENU, PREP, WAVE, VICTORY, DEFEAT }

## autoload는 인스펙터가 없어 @export를 못 쓰므로 상수로 불러온다. (architecture.md 8번 예외)
const CONFIG: GameConfig = preload("res://data/game_config.tres")

var state: State = State.MENU
## 현재(또는 곧 시작할) 웨이브. 1부터 시작.
var wave_number: int = 1
## 준비 시간 남은 초 (HUD가 읽는다)
var prep_time_left: float = 0.0


func _ready() -> void:
	Events.all_enemies_defeated.connect(_on_all_enemies_defeated)
	Events.base_destroyed.connect(_on_base_destroyed)


func _process(delta: float) -> void:
	if state != State.PREP:
		return
	prep_time_left = maxf(prep_time_left - delta, 0.0)
	if prep_time_left <= 0.0:
		start_wave()


## 새 게임 시작. main.tscn이 준비된 뒤(main.gd의 _ready) 호출한다.
## 듣는 쪽이 모두 connect한 뒤라 첫 prep_started를 놓치지 않는다.
func start_game() -> void:
	reset()
	_enter_prep()


## 처음 상태로 되돌린다. autoload는 씬을 다시 불러와도 값이 남기 때문에 필요하다.
func reset() -> void:
	wave_number = 1
	prep_time_left = 0.0
	_set_state(State.MENU)
	# TODO(#6): Economy가 생기면 Economy.reset()을 호출한다.


## 준비 시간이 끝나거나 '웨이브 시작' 버튼을 누르면 호출된다. PREP일 때만 동작한다.
func start_wave() -> void:
	if state != State.PREP:
		return
	prep_time_left = 0.0
	_set_state(State.WAVE)
	Events.wave_started.emit(wave_number)


func is_state(s: State) -> bool:
	return state == s


func _enter_prep() -> void:
	prep_time_left = CONFIG.prep_time
	_set_state(State.PREP)
	Events.prep_started.emit(wave_number)


func _set_state(new_state: State) -> void:
	if state == new_state:
		return
	state = new_state
	Events.game_state_changed.emit(state)


## 승리·패배는 최종 상태로, 한 판에 한 번만 들어온다.
func _end_game(is_victory: bool) -> void:
	_set_state(State.VICTORY if is_victory else State.DEFEAT)
	Events.game_over.emit(is_victory)


func _on_all_enemies_defeated() -> void:
	# 패배 뒤나 준비 시간에 늦게 온 시그널은 무시한다.
	if state != State.WAVE:
		return
	Events.wave_cleared.emit(wave_number)
	if wave_number >= CONFIG.total_waves:
		_end_game(true)
	else:
		wave_number += 1
		_enter_prep()


func _on_base_destroyed() -> void:
	# 승리 뒤 날아온 투사체 등으로 결과가 뒤집히지 않게 PREP/WAVE에서만 처리한다.
	if state != State.PREP and state != State.WAVE:
		return
	_end_game(false)


## 디버그 빌드 전용 테스트 키 (스포너·기지가 생기기 전 흐름 확인용)
##   F9  = 이번 웨이브 적 전멸 처리
##   F10 = 기지 파괴 처리
func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_F9:
			Events.all_enemies_defeated.emit()
		KEY_F10:
			Events.base_destroyed.emit()
