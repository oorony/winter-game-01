class_name BuildSlot
extends Area2D
## 건설 자리. 준비 시간(PREP)에만 클릭할 수 있다.
## - 빈 자리 클릭 → 건물 선택 메뉴 → 금화를 내고 건설
## - 지어진 자리 클릭 → 금화를 내고 업그레이드
## 충돌 레이어 4번(build_slots)에 있고, 마우스 클릭은 Area2D의 input_event로 받는다.

signal built(building: Building)
signal upgraded(building: Building)

## 지을 수 있는 건물 목록. 보통 BuildSlots(부모)가 한 번에 넣어준다.
@export var options: Array[BuildingData] = []

var building: Building = null

var _enabled: bool = false

@onready var _frame: ColorRect = $Frame
@onready var _label: Label = $Label
@onready var _menu: VBoxContainer = $Menu


func _ready() -> void:
	# Area2D가 마우스 클릭을 받으려면 뷰포트의 물리 피킹이 켜져 있어야 한다.
	get_viewport().physics_object_picking = true
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(4, true)
	input_event.connect(_on_input_event)
	Events.game_state_changed.connect(_on_game_state_changed)
	Events.gold_changed.connect(_on_gold_changed)
	_menu.hide()
	# 시그널을 connect한 뒤 현재 값을 한 번 읽는다 (architecture.md 2번 "듣는 쪽 규칙")
	_on_game_state_changed(GameManager.state)


func is_enabled() -> bool:
	return _enabled


func is_menu_open() -> bool:
	return _menu.visible


## 빈 자리에 건설. 성공하면 true.
func build(data: BuildingData) -> bool:
	if not _enabled or building != null or data == null or data.scene == null:
		return false
	if not Economy.spend_gold(data.build_cost):
		return false
	building = data.scene.instantiate() as Building
	add_child(building)
	building.setup(data)
	building.tree_exited.connect(_on_building_removed)
	_menu.hide()
	_refresh()
	built.emit(building)
	Events.building_built.emit(building)
	return true


## 다음 레벨 업그레이드 비용. 건물이 없거나 최대 레벨이면 -1.
func get_upgrade_cost() -> int:
	if building == null:
		return -1
	return building.data.get_upgrade_cost(building.level)


## 지어진 건물 업그레이드. 성공하면 true.
func upgrade() -> bool:
	if not _enabled or building == null:
		return false
	var cost: int = get_upgrade_cost()
	if cost < 0 or not Economy.spend_gold(cost):
		return false
	building.upgrade()
	_refresh()
	upgraded.emit(building)
	return true


func open_menu() -> void:
	if not _enabled or building != null:
		return
	_rebuild_menu()
	_menu.show()


func close_menu() -> void:
	_menu.hide()


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if building == null:
		if _menu.visible:
			close_menu()
		else:
			open_menu()
	else:
		upgrade()


func _on_game_state_changed(new_state: int) -> void:
	_enabled = new_state == GameManager.State.PREP
	if not _enabled:
		close_menu()
	_refresh()


func _on_gold_changed(_gold: int) -> void:
	_refresh()
	if _menu.visible:
		_rebuild_menu()


func _on_building_removed() -> void:
	# 건물이 파괴되면(queue_free) 다시 빈 자리가 된다.
	building = null
	if is_inside_tree():
		_refresh()


func _rebuild_menu() -> void:
	for child in _menu.get_children():
		child.queue_free()
	for data in options:
		var button := Button.new()
		button.text = "%s  %dG" % [data.display_name, data.build_cost]
		button.disabled = not Economy.can_afford_gold(data.build_cost)
		button.pressed.connect(build.bind(data))
		_menu.add_child(button)


func _refresh() -> void:
	modulate.a = 1.0 if _enabled else 0.5
	_frame.visible = building == null
	if building == null:
		_label.text = "+ 건설" if _enabled else ""
		_label.modulate = Color.WHITE
		return
	var cost: int = get_upgrade_cost()
	if cost < 0:
		_label.text = "%s Lv.%d\nMAX" % [building.data.display_name, building.level]
		_label.modulate = Color.WHITE
	else:
		_label.text = "%s Lv.%d\n업그레이드 %dG" % [building.data.display_name, building.level, cost]
		_label.modulate = Color.WHITE if Economy.can_afford_gold(cost) else Color(1, 0.5, 0.5)
