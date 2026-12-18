class_name BattleCamera
extends Camera2D
## 전장 카메라. target(영웅)이 정해지면 가로로만 따라가고, 없으면 시작 위치에 고정된다.
## 화면 밖이 보이지 않도록 Battlefield가 set_bounds()로 전장 크기를 알려준다.

@export var target: Node2D


## 전장 크기에 맞춰 카메라 이동 범위를 제한한다. (Battlefield._ready에서 호출)
func set_bounds(width: int, height: int) -> void:
	limit_left = 0
	limit_top = 0
	limit_right = width
	limit_bottom = height


func _process(_delta: float) -> void:
	if target != null and is_instance_valid(target):
		global_position.x = target.global_position.x
