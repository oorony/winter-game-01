extends SceneTree
## 건설 자리(BuildSlot) 테스트. main.tscn을 띄워 실제 흐름으로 확인한다.
## 실행: godot_console --headless --path . --script res://tests/test_build_slot.gd
## 통과하면 종료 코드 0, 실패 개수만큼 종료 코드가 올라간다.
## 주의: --script로 실행하는 테스트에서는 BuildSlot 같은 class_name 타입을 쓰지 않는다.
##       autoload(Events 등)가 등록되기 전에 컴파일돼 "Identifier not found" 에러가 나기 때문.

var fails := 0
var built_log: Array = []
var camera: Camera2D


func ok(c: bool, d: String) -> void:
	if c:
		print("PASS: ", d)
	else:
		fails += 1
		print("FAIL: ", d)


## world_pos(게임 좌표)를 왼쪽 클릭한다.
## headless 창은 64x64로 고정이라, 카메라를 클릭 지점으로 옮겨 화면 안에 들어오게 한 뒤 클릭한다.
func click(world_pos: Vector2) -> void:
	camera.global_position = world_pos
	await process_frame
	var pos: Vector2 = root.get_canvas_transform() * world_pos
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await physics_frame
		await process_frame


func _initialize() -> void:
	# 스크립트 에러로 멈춰도 30초 뒤 실패로 종료 (무한 대기 방지)
	create_timer(30.0).timeout.connect(func() -> void:
		print("TIMEOUT")
		quit(99))
	await process_frame
	var gm = root.get_node("GameManager")
	var eco = root.get_node("Economy")
	var ev = root.get_node("Events")
	ev.building_built.connect(func(b: Node2D) -> void: built_log.append(b))

	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var slots = main.get_node("BuildSlots")
	var list: Array = slots.get_slots()
	var bf = main.get_node("Battlefield")
	camera = bf.camera
	camera.target = null  # 카메라가 영웅을 따라가면 click()이 옮긴 위치가 되돌아간다

	ok(list.size() == 4, "건설 자리 4개 (후방 2, 전방 2)")
	ok(slots.global_position == bf.get_base_position(), "BuildSlots가 기지 위치로 이동")
	var xs: Array = list.map(func(s): return s.global_position.x)
	ok(xs == [160.0, 320.0, 640.0, 800.0], "자리 x 좌표 = 기지 480 기준 ±160, ±320  %s" % [xs])
	ok(slots.options.size() >= 1 and list.all(func(s): return s.options == slots.options), "모든 자리에 같은 건물 목록 전달 (%d종)" % slots.options.size())
	ok(list.all(func(s): return s.get_collision_layer_value(4) and s.collision_mask == 0), "자리 = 레이어 4번(build_slots)")
	ok(gm.state == gm.State.PREP and list.all(func(s): return s.is_enabled()), "PREP에서 건설 가능")

	var slot = list[1]  # RearSlot1 (x=320)
	var data = slot.options[0]
	# 실제 마우스 클릭: 빈 자리 → 메뉴 열림
	await click(Vector2(320, 520))
	ok(slot.is_menu_open(), "빈 자리 클릭 → 메뉴 열림 (Area2D input_event)")
	var buttons: Array = slot.get_node("Menu").get_children().filter(func(n): return not n.is_queued_for_deletion())
	ok(buttons.size() == slot.options.size() and buttons[0].text.contains("%dG" % data.build_cost), "메뉴에 건물별 버튼과 비용 표시 (%d개)" % buttons.size())
	await click(Vector2(320, 520))
	ok(not slot.is_menu_open(), "다시 클릭 → 메뉴 닫힘")

	var gold_before: int = eco.gold
	buttons[0].pressed.emit()
	ok(slot.building != null and eco.gold == gold_before - data.build_cost, "건설 → 금화 %d 차감" % data.build_cost)
	ok(built_log.size() == 1 and built_log[0] == slot.building, "Events.building_built emit")
	var b = slot.building
	ok(b.is_in_group("allies") and b.is_in_group("buildings") and b.get_collision_layer_value(2), "건물 = 그룹 allies·buildings, 레이어 2번")
	ok(b.level == 1 and slot.get_upgrade_cost() == data.upgrade_costs[0], "Lv.1, 다음 업그레이드 비용 %d" % data.upgrade_costs[0])
	ok(not slot.build(data), "이미 지은 자리엔 다시 건설 불가")

	# 업그레이드: 실제 클릭
	eco.add_gold(1000)
	gold_before = eco.gold
	await click(Vector2(320, 520))
	ok(b.level == 2 and eco.gold == gold_before - data.upgrade_costs[0], "지은 자리 클릭 → 업그레이드 Lv.2")
	ok(slot.upgrade() and b.level == 3, "Lv.3 (최대)")
	ok(slot.get_upgrade_cost() == -1 and not slot.upgrade() and b.level == 3, "최대 레벨에선 업그레이드 안 됨")
	ok(slot.get_node("Label").text.contains("MAX"), "라벨에 MAX 표시")

	# 금화 부족
	var other = list[2]
	eco.spend_gold(eco.gold)
	ok(not other.build(data) and other.building == null and eco.gold == 0, "금화 부족 → 건설 실패, 금화 그대로")

	# 웨이브 중엔 불가
	eco.add_gold(500)
	other.open_menu()
	gm.start_wave()
	ok(not other.is_enabled() and not other.is_menu_open(), "WAVE 시작 → 건설 끔, 메뉴 닫힘")
	ok(not other.build(data) and not slot.upgrade(), "WAVE 중 건설·업그레이드 불가")
	await click(Vector2(640, 520))
	ok(not other.is_menu_open(), "WAVE 중 클릭해도 반응 없음")
	ev.all_enemies_defeated.emit()
	ok(gm.state == gm.State.PREP and other.is_enabled(), "다음 PREP → 다시 건설 가능")

	# 건물 파괴 → 빈 자리
	b.queue_free()
	await process_frame
	ok(slot.building == null and slot.get_node("Frame").visible, "건물이 파괴되면 빈 자리로 돌아감")

	print("FAILURES: ", fails)
	main.queue_free()
	await process_frame
	quit(fails)
