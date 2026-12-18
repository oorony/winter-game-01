class_name EnemyData
extends Resource
## 적 숫자 데이터. 값은 data/enemies/*.tres에서 조정한다.

@export var max_health: int = 30
@export var move_speed: float = 60.0
@export var attack_damage: int = 5
## 공격이 닿는 거리 (px)
@export var attack_range: float = 50.0
## 공격 사이 간격 (초). 작을수록 빠르다.
@export var attack_interval: float = 1.0
@export var xp_reward: int = 1
