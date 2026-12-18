class_name BattleCamera
extends Camera2D
## 전장 카메라. target(영웅)이 정해지면 가로로만 따라가고, 없으면 시작 위치에 고정된다.
## 화면 밖이 보이지 않도록 전장 크기에 맞춰 limit을 건다.

@export var target: Node2D
@export var battlefield_width: int = 2560
@export var battlefield_height: int = 720


func _ready() -> void:
	limit_left = 0
	limit_top = 0
	limit_right = battlefield_width
	limit_bottom = battlefield_height


func _process(_delta: float) -> void:
	if target != null and is_instance_valid(target):
		global_position.x = target.global_position.x
