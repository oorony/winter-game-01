class_name BuildingData
extends Resource
## 건물 한 종류의 숫자 데이터. data/buildings/*.tres에 값을 넣는다. (architecture.md 8번)
## 방어탑·금화 건물처럼 종류별 값(공격력, 생산량 등)은 이 클래스를 상속해 추가한다.

## 메뉴·라벨에 보일 이름
@export var display_name: String = "건물"
## 지을 때 생성할 씬 (루트는 Building을 상속한 StaticBody2D)
@export var scene: PackedScene
## 건설 비용(금화)
@export var build_cost: int = 50
## 레벨별 업그레이드 비용. [Lv1→2 비용, Lv2→3 비용, ...] — 개수 + 1 이 최대 레벨
@export var upgrade_costs: Array[int] = [60, 90]
## 최대 체력 (건물 씬이 Health.setup()에 쓴다)
@export var max_health: int = 200


func get_max_level() -> int:
	return upgrade_costs.size() + 1


## level에서 다음 레벨로 올리는 비용. 최대 레벨이면 -1.
func get_upgrade_cost(level: int) -> int:
	var index: int = level - 1
	if index < 0 or index >= upgrade_costs.size():
		return -1
	return upgrade_costs[index]
