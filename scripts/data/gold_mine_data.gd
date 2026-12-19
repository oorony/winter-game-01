class_name GoldMineData
extends BuildingData
## 금화 건물 숫자 데이터. data/buildings/gold_mine.tres에 값을 넣는다.

## 레벨별로 웨이브가 끝날 때 주는 금화 [Lv1, Lv2, Lv3]
@export var gold_per_level: Array[int] = [20, 35, 55]


func get_gold(level: int) -> int:
	return gold_per_level[clampi(level - 1, 0, gold_per_level.size() - 1)]
