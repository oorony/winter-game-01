extends Node
## 재화 관리 (autoload 이름: Economy)
##
## 금화 보유량과 증감을 한 곳에서 관리한다. (docs/architecture.md 3번)
## 값은 반드시 함수로만 바꾼다. 밖에서 Economy.gold = 100 처럼 대입하지 않는다.
## 값이 바뀌면 Events.gold_changed를 emit한다.
## 2단계에서 마나·엘릭서·경험치가 여기에 추가된다.

## autoload는 @export를 못 쓰므로 상수로 불러온다. (architecture.md 8번 예외)
const CONFIG: GameConfig = preload("res://data/game_config.tres")

var gold: int = 0


func _ready() -> void:
	gold = CONFIG.starting_gold
	Events.wave_cleared.connect(_on_wave_cleared)


## 모든 재화를 시작값으로 되돌린다. GameManager.reset()이 호출한다.
func reset() -> void:
	gold = CONFIG.starting_gold
	Events.gold_changed.emit(gold)


func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	Events.gold_changed.emit(gold)


## 금화를 쓴다. 부족하면 아무것도 빼지 않고 false를 돌려준다.
func spend_gold(amount: int) -> bool:
	if amount < 0 or not can_afford_gold(amount):
		return false
	if amount == 0:
		return true
	gold -= amount
	Events.gold_changed.emit(gold)
	return true


func can_afford_gold(amount: int) -> bool:
	return gold >= amount


## 웨이브를 막으면 기본 보상 지급. (금화 건물 보상은 각 건물이 따로 add_gold 한다)
func _on_wave_cleared(_wave_number: int) -> void:
	add_gold(CONFIG.wave_clear_gold)
