class_name DefenseTower
extends Building
## 방어탑: 사거리 안에서 가장 가까운 적을 공격 간격마다 자동 공격한다.
## 사거리 감지 Area2D는 mask 3번(enemies)만 켜고, 자기 layer는 끈다. (architecture.md 6번)
## 공격은 Health.of(적).take_damage() — 적의 종류를 몰라도 된다.

@onready var health: Health = $Health
@onready var _range_area: Area2D = $RangeArea
@onready var _range_shape: CollisionShape2D = $RangeArea/CollisionShape2D
@onready var _attack_timer: Timer = $AttackTimer
@onready var _shot_line: Line2D = $ShotLine
@onready var _muzzle: Marker2D = $Muzzle

var _tower_data: DefenseTowerData


func _on_setup() -> void:
	_tower_data = data as DefenseTowerData
	_range_area.collision_layer = 0
	_range_area.collision_mask = 0
	_range_area.set_collision_mask_value(3, true)
	# 씬 파일의 원형 모양을 여러 탑이 공유하지 않도록 새로 만든다.
	_range_shape.shape = CircleShape2D.new()
	health.died.connect(_on_died)
	health.setup(data.max_health)
	_attack_timer.wait_time = _tower_data.attack_interval
	_attack_timer.timeout.connect(_on_attack_timer_timeout)
	_attack_timer.start()
	_apply_level()


func _on_level_changed() -> void:
	_apply_level()


func get_damage() -> int:
	return _tower_data.get_damage(level)


func get_range() -> float:
	return _tower_data.get_range(level)


## 사거리 안의 살아 있는 적 중 가장 가까운 것. 없으면 null.
func find_target() -> Node2D:
	var best: Node2D = null
	var best_distance: float = INF
	for body in _range_area.get_overlapping_bodies():
		if not body.is_in_group("enemies"):
			continue
		var target_health: Health = Health.of(body)
		if target_health == null or target_health.is_dead():
			continue
		var distance: float = global_position.distance_to(body.global_position)
		if distance < best_distance:
			best_distance = distance
			best = body
	return best


func _apply_level() -> void:
	(_range_shape.shape as CircleShape2D).radius = get_range()


func _on_attack_timer_timeout() -> void:
	var target: Node2D = find_target()
	if target == null:
		return
	Health.of(target).take_damage(get_damage())
	_show_shot(target.global_position)


func _show_shot(target_position: Vector2) -> void:
	_shot_line.points = [to_local(_muzzle.global_position), to_local(target_position)]
	_shot_line.visible = true
	get_tree().create_timer(0.08).timeout.connect(func() -> void:
		if is_instance_valid(_shot_line):
			_shot_line.visible = false)


func _on_died() -> void:
	# 파괴되면 사라지고, 건설 자리는 다시 빈 자리가 된다 (BuildSlot이 tree_exited를 듣는다).
	queue_free()
