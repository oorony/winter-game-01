class_name Building
extends StaticBody2D
## 모든 건물(방어탑, 금화 건물, 소환 건물)의 공통 부모 스크립트.
## 건설 자리(BuildSlot)가 setup()과 upgrade()를 호출한다.
## 종류별 동작은 이 스크립트를 상속해 _on_setup() / _on_level_changed()를 덮어쓴다.

signal level_changed(level: int)

var data: BuildingData
var level: int = 1


func _ready() -> void:
	# 그룹·충돌 레이어 규약(architecture.md 6번)을 여기서 강제해 씬마다 빠뜨리지 않게 한다.
	add_to_group("allies")
	add_to_group("buildings")
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(2, true)


func setup(building_data: BuildingData) -> void:
	data = building_data
	level = 1
	_on_setup()
	level_changed.emit(level)


func can_upgrade() -> bool:
	return data != null and level < data.get_max_level()


func upgrade() -> void:
	if not can_upgrade():
		return
	level += 1
	_on_level_changed()
	level_changed.emit(level)


## 상속한 건물이 덮어쓴다. 예) Health.setup(data.max_health)
func _on_setup() -> void:
	pass


## 상속한 건물이 덮어쓴다. 예) 공격력 증가, 생산량 증가
func _on_level_changed() -> void:
	pass
