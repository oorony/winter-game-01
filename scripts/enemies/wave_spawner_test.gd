extends Node2D
## 웨이브 스포너 확인용 테스트 씬. 에디터에서 F6으로 실행하면 1번 웨이브가 바로 시작된다.
## 화면 없이(--headless) 실행하면 1~5번 웨이브를 자동 검사한 뒤 종료한다.

var _failures: int = 0
var _spawned: int = 0
var _defeated_count: int = 0

@onready var _battlefield: Battlefield = $Battlefield
@onready var _hero: Hero = $Hero
@onready var _spawner: WaveSpawner = $WaveSpawner
@onready var _enemies: Node2D = $Enemies


func _ready() -> void:
	_enemies.child_entered_tree.connect(func(_enemy: Node) -> void: _spawned += 1)
	Events.all_enemies_defeated.connect(func() -> void: _defeated_count += 1)
	_battlefield.set_camera_target(_hero)
	if DisplayServer.get_name() == "headless":
		_check_data()
		await _check_waves()
		await _check_stops_on_defeat()
		print("웨이브 자동 검사 실패 ", _failures, "개")
		get_tree().quit(1 if _failures > 0 else 0)
	else:
		GameManager.start_game()
		GameManager.start_wave()


func _check_data() -> void:
	_check(_spawner.waves.size() == GameManager.CONFIG.total_waves, "웨이브 데이터 수 = total_waves")
	var is_harder: bool = true
	for i: int in range(1, _spawner.waves.size()):
		is_harder = is_harder and _count(i) > _count(i - 1)
	_check(is_harder, "뒤 웨이브일수록 적이 많음")


func _check_waves() -> void:
	GameManager.start_game()
	for i: int in _spawner.waves.size():
		_spawned = 0
		_defeated_count = 0
		GameManager.start_wave()
		await _wait_physics(2)
		if i == 0:
			await _check_first_wave()
		var limit: int = 60 * 120
		while GameManager.state == GameManager.State.WAVE and limit > 0:
			_kill_all()
			await get_tree().physics_frame
			limit -= 1
		_check(_spawned == _count(i) and _defeated_count == 1,
			"웨이브 %d: %d마리 모두 내보내고 처치 알림 1번" % [i + 1, _count(i)])
	_check(GameManager.state == GameManager.State.VICTORY, "마지막 웨이브까지 막으면 승리")


func _check_first_wave() -> void:
	var enemy: Node2D = _enemies.get_child(0)
	_check(_spawned == 1, "시작하자마자 첫 적 등장")
	_check(enemy.global_position.distance_to(_battlefield.get_enemy_spawn_position()) < 10.0, "전장 오른쪽 등장 위치에서 나옴")
	var interval: float = _spawner.waves[0].entries[0].interval
	await _wait_physics(roundi(interval * 60.0) - 10)
	_check(_spawned == 1, "interval 전에는 다음 적이 안 나옴")
	await _wait_physics(20)
	_check(_spawned == 2, "interval 뒤 다음 적 등장")
	_kill_all()
	await _wait_physics(5)
	_check(GameManager.state == GameManager.State.WAVE, "나온 적이 다 죽어도 남은 적이 있으면 안 끝남")


func _check_stops_on_defeat() -> void:
	GameManager.start_game()
	GameManager.start_wave()
	await _wait_physics(2)
	Events.base_destroyed.emit()
	_spawned = 0
	await _wait_physics(60 * 5)
	_check(GameManager.state == GameManager.State.DEFEAT and _spawned == 0, "패배하면 더 내보내지 않음")


func _count(index: int) -> int:
	var total: int = 0
	for entry: WaveEntry in _spawner.waves[index].entries:
		total += entry.count
	return total


func _kill_all() -> void:
	for enemy: Node in _enemies.get_children():
		Health.of(enemy).take_damage(99999)


func _wait_physics(frames: int) -> void:
	for i: int in frames:
		await get_tree().physics_frame


func _check(passed: bool, description: String) -> void:
	if passed:
		print("PASS: ", description)
	else:
		_failures += 1
		push_error("FAIL: " + description)
