class_name BuildSlots
extends Node2D
## 기지 양옆 건설 자리 묶음. 메인 기지 위치로 이동하고, 모든 자리에 같은 건물 목록을 넣는다.
## 새 건물(방어탑, 금화 건물 등)은 이 노드의 options에 .tres만 추가하면 모든 자리 메뉴에 나타난다.

## 위치 기준이 되는 전장 (main.tscn에서 지정)
@export var battlefield: Battlefield
## 모든 건설 자리에서 지을 수 있는 건물 목록
@export var options: Array[BuildingData] = []


func _ready() -> void:
	if battlefield != null:
		global_position = battlefield.get_base_position()
	for slot in get_slots():
		slot.options = options


func get_slots() -> Array[BuildSlot]:
	var slots: Array[BuildSlot] = []
	for child in get_children():
		if child is BuildSlot:
			slots.append(child)
	return slots
