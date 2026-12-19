class_name DefenseTowerData
extends BuildingData
## 방어탑 숫자 데이터. data/buildings/defense_tower.tres에 값을 넣는다.
## 레벨별 값은 배열로: [Lv1, Lv2, Lv3]. 배열 길이는 최대 레벨(upgrade_costs 개수 + 1)과 같게 맞춘다.

## 레벨별 공격력
@export var damage_per_level: Array[int] = [8, 12, 18]
## 레벨별 사거리(px)
@export var range_per_level: Array[float] = [280.0, 320.0, 360.0]
## 공격 간격(초)
@export var attack_interval: float = 0.8


func get_damage(level: int) -> int:
	return damage_per_level[clampi(level - 1, 0, damage_per_level.size() - 1)]


func get_range(level: int) -> float:
	return range_per_level[clampi(level - 1, 0, range_per_level.size() - 1)]
