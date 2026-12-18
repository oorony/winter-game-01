class_name MainBase
extends StaticBody2D
## 메인 기지. 체력(Health)이 0이 되면 Events.base_destroyed를 보내 패배로 이어진다.
## 씬 루트가 물리 몸체이고 그룹·Health를 루트에 둔다 → 적은 Health.of(body)로 바로 공격할 수 있다.
## (architecture.md 5번, 6번)

## 체력 등 숫자 데이터
@export var data: BaseData
## 위치 기준이 되는 전장. 지정하면 기지 자리(BaseSpot)로 이동한다.
@export var battlefield: Battlefield

@onready var health: Health = $Health
@onready var _hp_bar: ProgressBar = $HpBar
@onready var _body: ColorRect = $Body


func _ready() -> void:
	add_to_group("allies")
	add_to_group("base")
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(2, true)
	if battlefield != null:
		global_position = battlefield.get_base_position()

	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	# 자식 Health의 _ready가 먼저 돌았으므로, .tres 값은 setup()으로 넣는다.
	health.setup(data.max_health if data != null else 1000)


func _on_health_changed(current: int, max_value: int) -> void:
	_hp_bar.max_value = max_value
	_hp_bar.value = current


func _on_died() -> void:
	_body.color = _body.color.darkened(0.6)
	Events.base_destroyed.emit()
