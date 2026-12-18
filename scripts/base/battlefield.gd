class_name Battlefield
extends Node2D
## 한 줄 전장: 배경, 지면(world 레이어), 카메라, 주요 위치 마커.
## 다른 씬은 이 노드의 좌표 정보(get_base_position 등)를 @export로 받아 배치에 쓴다.

@export var width: int = 2560
@export var ground_y: float = 600.0

@onready var base_spot: Marker2D = $BaseSpot
@onready var enemy_spawn: Marker2D = $EnemySpawn
@onready var camera: BattleCamera = $BattleCamera


func get_base_position() -> Vector2:
	return base_spot.global_position


func get_enemy_spawn_position() -> Vector2:
	return enemy_spawn.global_position


## 영웅처럼 카메라가 따라갈 대상을 지정한다. (예: main.tscn에서 Hero 추가 후 호출)
func set_camera_target(target: Node2D) -> void:
	camera.target = target
