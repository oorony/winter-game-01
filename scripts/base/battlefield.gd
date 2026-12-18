class_name Battlefield
extends Node2D
## 한 줄 전장: 배경, 지면(world 레이어), 카메라, 주요 위치 마커.
## 다른 씬은 이 노드의 좌표 정보(get_base_position 등)를 @export로 받아 배치에 쓴다.
##
## 전장 크기는 이 노드의 width / ground_y만 바꾸면 된다.
## _ready에서 하늘·지면·충돌 모양·카메라 limit·적 등장 위치에 전달한다.
## (에디터 화면의 네모 크기는 실행해야 바뀐다)

## 전장 전체 폭(px)
@export var width: int = 2560
## 화면 높이(px). 카메라 아래쪽 limit이 된다.
@export var height: int = 720
## 지면 윗면의 y 좌표
@export var ground_y: float = 600.0
## 적 등장 위치가 오른쪽 끝에서 얼마나 안쪽인지(px)
@export var enemy_spawn_margin: float = 60.0

@onready var base_spot: Marker2D = $BaseSpot
@onready var enemy_spawn: Marker2D = $EnemySpawn
@onready var camera: BattleCamera = $BattleCamera
@onready var _sky: ColorRect = $Sky
@onready var _rear_zone: ColorRect = $RearZone
@onready var _ground: StaticBody2D = $Ground
@onready var _ground_shape: CollisionShape2D = $Ground/CollisionShape2D
@onready var _ground_rect: ColorRect = $Ground/GroundRect


func _ready() -> void:
	_apply_size()


func get_base_position() -> Vector2:
	return base_spot.global_position


func get_enemy_spawn_position() -> Vector2:
	return enemy_spawn.global_position


## 영웅처럼 카메라가 따라갈 대상을 지정한다. (예: main.tscn에서 Hero 추가 후 호출)
func set_camera_target(target: Node2D) -> void:
	camera.target = target


func _apply_size() -> void:
	var ground_height: float = height - ground_y

	_sky.size = Vector2(width, ground_y)
	_rear_zone.size.y = ground_y

	_ground.position = Vector2(0.0, ground_y)
	_ground_rect.size = Vector2(width, ground_height)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, ground_height)
	_ground_shape.shape = shape
	_ground_shape.position = shape.size / 2.0

	base_spot.position.y = ground_y
	enemy_spawn.position = Vector2(width - enemy_spawn_margin, ground_y)

	camera.set_bounds(width, height)
