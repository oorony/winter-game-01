extends SceneTree
## 방어탑 테스트. 세진의 적이 없어도 되도록 규약대로 만든 더미 적을 쓴다.
## 실행: godot_console --headless --path . --script res://tests/test_defense_tower.gd
## --script 테스트에서는 class_name 타입을 쓰지 않는다 (autoload보다 먼저 컴파일되기 때문).

var fails := 0
var health_script: Script


func ok(c: bool, d: String) -> void:
	if c:
		print("PASS: ", d)
	else:
		fails += 1
		print("FAIL: ", d)


## architecture.md 규약대로: 루트 = CharacterBody2D(레이어 3번), 그룹 enemies, 자식 Health
func make_dummy(parent: Node, pos: Vector2, hp: int, group: String = "enemies", layer: int = 3) -> CharacterBody2D:
	var body := CharacterBody2D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	body.set_collision_layer_value(layer, true)
	body.add_to_group(group)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(40, 60)
	shape.shape = rect
	shape.position = Vector2(0, -30)
	body.add_child(shape)
	var h: Node = health_script.new()
	h.name = "Health"
	body.add_child(h)
	parent.add_child(body)
	body.global_position = pos
	h.setup(hp)
	return body


func wait(seconds: float) -> void:
	await create_timer(seconds, true, true).timeout


func _initialize() -> void:
	create_timer(40.0).timeout.connect(func() -> void:
		print("TIMEOUT")
		quit(99))
	health_script = load("res://scripts/combat/health.gd")
	await process_frame
	var eco = root.get_node("Economy")

	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var slots = main.get_node("BuildSlots")
	var enemies: Node = main.get_node("Enemies")
	var slot = slots.get_slots()[2]  # FrontSlot1 (x=640)
	var data = slots.options[0]

	ok(slots.options.size() == 1 and data.display_name == "방어탑", "건설 메뉴 = 방어탑 (임시 건물 교체)")
	ok(slot.build(data), "방어탑 건설")
	var tower = slot.building
	var tower_health = tower.get_node("Health")
	ok(tower_health.max_health == data.max_health and tower_health.current == data.max_health, "탑 체력 = .tres %d (setup)" % data.max_health)
	ok(tower.is_in_group("buildings") and tower.get_collision_layer_value(2), "탑 = 그룹 buildings, 레이어 2번")
	var area: Area2D = tower.get_node("RangeArea")
	ok(area.collision_layer == 0 and area.get_collision_mask_value(3) and not area.get_collision_mask_value(2), "사거리 Area2D: layer 없음, mask 3번만")
	ok(tower.get_range() == 280.0 and tower.get_damage() == 8, "Lv.1 사거리 280, 공격력 8")

	var tower_x: float = tower.global_position.x
	var near = make_dummy(enemies, Vector2(tower_x + 150, 600), 100)
	var far = make_dummy(enemies, Vector2(tower_x + 250, 600), 100)
	var out_of_range = make_dummy(enemies, Vector2(tower_x + 600, 600), 100)
	var ally_dummy = make_dummy(enemies, Vector2(tower_x + 100, 600), 100, "allies", 2)
	await wait(2.0)
	var near_hp: int = Health_of(near).current
	ok(near_hp < 100 and (100 - near_hp) % 8 == 0, "가장 가까운 적만 공격 (near %d)" % near_hp)
	ok(Health_of(far).current == 100, "더 먼 적은 아직 안 맞음")
	ok(Health_of(out_of_range).current == 100, "사거리 밖 적은 안 맞음")
	ok(Health_of(ally_dummy).current == 100, "아군(레이어 2번)은 감지·공격 안 함")
	ok(tower.get_node("ShotLine") != null, "공격 이펙트 노드 있음")

	# near 처치 → far로 전환
	Health_of(near).take_damage(1000)
	await wait(1.2)
	ok(Health_of(far).current < 100, "가까운 적이 죽으면 다음 적 공격 (far %d)" % Health_of(far).current)

	# 업그레이드
	eco.add_gold(500)
	ok(slot.upgrade() and tower.level == 2, "업그레이드 Lv.2")
	ok(tower.get_damage() == 12 and is_equal_approx(area.get_node("CollisionShape2D").shape.radius, 320.0), "Lv.2 공격력 12, 사거리 320 반영")

	# 탑 파괴 → 빈 자리
	tower_health.take_damage(99999)
	await process_frame
	await process_frame
	ok(slot.building == null and not is_instance_valid(tower), "탑 체력 0 → 사라지고 빈 자리")

	print("FAILURES: ", fails)
	main.queue_free()
	await process_frame
	quit(fails)


func Health_of(node: Node) -> Node:
	return node.get_node_or_null("Health")
