extends Node2D
## 스테이지 루트. 자식 씬들이 모두 준비된 뒤(_ready) 게임을 시작한다.
## (docs/architecture.md 2번 "게임 시작과 다시하기")

@export var battlefield: Battlefield
@export var hero: Hero


func _ready() -> void:
	battlefield.set_camera_target(hero)
	# TODO(#5): GameManager가 생기면 아래 줄의 주석을 푼다.
	# GameManager.start_game()
