class_name Hud
extends CanvasLayer
## 화면 위 정보 표시: 금화, 기지 체력, 웨이브 번호, 준비 시간 남은 초, 웨이브 시작 버튼, 승패 문구.
## 값은 시그널로 갱신하고, 시작할 때 현재 값을 한 번 읽는다. (architecture.md 2번 "듣는 쪽 규칙")
## HUD는 값을 표시만 하고 바꾸지 않는다. 버튼은 GameManager.start_wave()를 부를 뿐이다.

## 체력을 보여줄 메인 기지 (main.tscn에서 지정)
@export var base: MainBase

@onready var _gold_label: Label = %GoldLabel
@onready var _base_hp_label: Label = %BaseHpLabel
@onready var _base_hp_bar: ProgressBar = %BaseHpBar
@onready var _wave_label: Label = %WaveLabel
@onready var _timer_label: Label = %TimerLabel
@onready var _start_wave_button: Button = %StartWaveButton
@onready var _result_label: Label = %ResultLabel


func _ready() -> void:
	Events.gold_changed.connect(_on_gold_changed)
	Events.prep_started.connect(_on_wave_number_changed)
	Events.wave_started.connect(_on_wave_number_changed)
	Events.game_state_changed.connect(_on_game_state_changed)
	Events.game_over.connect(_on_game_over)
	_start_wave_button.pressed.connect(_on_start_wave_pressed)
	if base != null:
		base.health.health_changed.connect(_on_base_health_changed)

	# 초기값 한 번 반영
	_on_gold_changed(Economy.gold)
	_on_wave_number_changed(GameManager.wave_number)
	_on_game_state_changed(GameManager.state)
	if base != null:
		_on_base_health_changed(base.health.current, base.health.max_health)
	_result_label.hide()


func _process(_delta: float) -> void:
	if GameManager.is_state(GameManager.State.PREP):
		_timer_label.text = "다음 웨이브까지 %d초" % ceili(GameManager.prep_time_left)


func _on_gold_changed(gold: int) -> void:
	_gold_label.text = "금화 %d" % gold


func _on_base_health_changed(current: int, max_value: int) -> void:
	_base_hp_label.text = "기지 %d / %d" % [current, max_value]
	_base_hp_bar.max_value = max_value
	_base_hp_bar.value = current


func _on_wave_number_changed(_wave_number: int) -> void:
	_update_wave_label()


## 웨이브 번호와 상태를 함께 보고 만든다. (시그널 순서에 따라 서로 덮어쓰지 않게 한 곳에서)
func _update_wave_label() -> void:
	var text: String = "웨이브 %d / %d" % [GameManager.wave_number, GameManager.CONFIG.total_waves]
	if GameManager.is_state(GameManager.State.WAVE):
		text += " 진행 중"
	_wave_label.text = text


func _on_game_state_changed(new_state: int) -> void:
	var is_prep: bool = new_state == GameManager.State.PREP
	_start_wave_button.visible = is_prep
	_timer_label.visible = is_prep
	_update_wave_label()
	if new_state == GameManager.State.PREP or new_state == GameManager.State.MENU:
		_result_label.hide()


func _on_game_over(is_victory: bool) -> void:
	_result_label.text = "클리어!" if is_victory else "패배..."
	_result_label.modulate = Color(1, 0.9, 0.4) if is_victory else Color(1, 0.45, 0.45)
	_result_label.show()


func _on_start_wave_pressed() -> void:
	GameManager.start_wave()
