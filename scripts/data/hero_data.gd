class_name HeroData
extends Resource
## 영웅 숫자 데이터. 값은 data/hero/hero.tres에서 조정한다.

@export var max_health: int = 100
@export var move_speed: float = 260.0
@export var attack_damage: int = 10
## 공격이 닿는 거리 (px)
@export var attack_range: float = 140.0
## 공격 사이 간격 (초). 작을수록 빠르다.
@export var attack_interval: float = 0.6
