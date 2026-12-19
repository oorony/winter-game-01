class_name BaseData
extends Resource
## 메인 기지 숫자 데이터. data/base/main_base.tres에 값을 넣는다. (architecture.md 8번)
## 기지 업그레이드(체력·기능 증가)가 생기면 여기에 레벨별 값을 추가한다.

## 최대 체력
@export var max_health: int = 1000
