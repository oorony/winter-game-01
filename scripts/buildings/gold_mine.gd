class_name GoldMine
extends Building
## 금화 건물: 웨이브를 막을 때마다(Events.wave_cleared) 레벨에 맞는 금화를 준다.
## 웨이브 기본 보상(Economy)과 별개로, 각 금화 건물이 스스로 Economy.add_gold()를 부른다.

## 지급할 때 "+N" 글자가 떠오르는 시간(초)
const POPUP_TIME: float = 1.0

@onready var health: Health = $Health
@onready var _popup: Label = $GoldPopup

var _mine_data: GoldMineData


func _on_setup() -> void:
	_mine_data = data as GoldMineData
	health.died.connect(_on_died)
	health.setup(data.max_health)
	Events.wave_cleared.connect(_on_wave_cleared)
	_popup.hide()


func get_gold() -> int:
	return _mine_data.get_gold(level)


func _on_wave_cleared(_wave_number: int) -> void:
	var amount: int = get_gold()
	Economy.add_gold(amount)
	_show_popup(amount)


func _show_popup(amount: int) -> void:
	_popup.text = "+%d" % amount
	_popup.position.y = -150.0
	_popup.modulate.a = 1.0
	_popup.show()
	var tween := create_tween()
	tween.tween_property(_popup, "position:y", -190.0, POPUP_TIME)
	tween.parallel().tween_property(_popup, "modulate:a", 0.0, POPUP_TIME)
	tween.tween_callback(_popup.hide)


func _on_died() -> void:
	queue_free()
