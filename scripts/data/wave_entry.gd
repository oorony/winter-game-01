class_name WaveEntry
extends Resource
## 웨이브 안의 한 묶음: 어떤 적을 몇 마리, 몇 초 간격으로 내보낼지.

@export var enemy_scene: PackedScene
@export var count: int = 1
## 한 마리를 내보낸 뒤 다음 적까지 기다리는 시간 (초)
@export var interval: float = 1.0
