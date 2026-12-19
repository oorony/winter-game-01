class_name WaveSpawner
extends Node
## 웨이브가 시작되면 WaveData대로 적을 내보내고, 모두 내보낸 뒤 전부 죽으면 알린다.

## 1번 웨이브부터 순서대로.
@export var waves: Array[WaveData] = []
## 적을 자식으로 넣을 노드 (main.tscn의 Enemies).
@export var container: Node2D
## 적 등장 위치를 알려주는 전장.
@export var battlefield: Battlefield

var _is_active: bool = false
var _queue: Array[WaveEntry] = []
var _time_to_next: float = 0.0
var _alive: Array[Node2D] = []


func _ready() -> void:
	Events.wave_started.connect(_on_wave_started)
	Events.game_state_changed.connect(_on_game_state_changed)
	Events.enemy_killed.connect(_on_enemy_killed)


func _physics_process(delta: float) -> void:
	if not _is_active:
		return
	_time_to_next -= delta
	if not _queue.is_empty() and _time_to_next <= 0.0:
		var entry: WaveEntry = _queue.pop_front()
		_spawn(entry.enemy_scene)
		_time_to_next += entry.interval
	if _queue.is_empty() and _alive.is_empty():
		_is_active = false
		Events.all_enemies_defeated.emit()


func _spawn(enemy_scene: PackedScene) -> void:
	var enemy: Node2D = enemy_scene.instantiate()
	enemy.position = container.to_local(battlefield.get_enemy_spawn_position())
	_alive.append(enemy)
	container.add_child(enemy)


func _on_wave_started(wave_number: int) -> void:
	_queue.clear()
	_alive.clear()
	_time_to_next = 0.0
	if wave_number < 1 or wave_number > waves.size():
		push_error("웨이브 %d의 WaveData가 없습니다 (등록된 웨이브 %d개)" % [wave_number, waves.size()])
		return
	# 묶음을 한 마리 단위로 펼쳐 순서대로 꺼내 쓴다.
	for entry: WaveEntry in waves[wave_number - 1].entries:
		for i: int in entry.count:
			_queue.append(entry)
	_is_active = true


## 패배 등으로 웨이브가 끝나면 더 내보내지 않는다.
func _on_game_state_changed(new_state: int) -> void:
	if new_state != GameManager.State.WAVE:
		_is_active = false


func _on_enemy_killed(enemy: Node2D, _xp_reward: int) -> void:
	_alive.erase(enemy)
