extends Node3D

var nickname = "tt_darkblade"
var trophies = 86063
var gems = 1000000
var coins = 2000
var power_points = 2268
var bling = 36000

var pro_rank = false
var ranked_games = 0

var state = "loading"
var mode = "Ранговый бой"

var world = Node3D.new()
var ui = CanvasLayer.new()
var camera = Camera3D.new()

var fighters = []
var bullets = []
var obstacles = []

var player
var preview
var hud

var match_time = 90.0
var score = [0.0, 0.0]

var move_input = Vector2.ZERO
var aim_input = Vector2.ZERO

var move_finger = -1
var aim_finger = -1

var move_origin = Vector2.ZERO
var aim_origin = Vector2.ZERO

var move_knob
var aim_knob

var blue = Color("#279aff")
var red = Color("#ff3659")
var gold = Color("#ffcb20")
var purple = Color("#7739d5")


func _ready():
	randomize()

	add_child(world)
	add_child(ui)
	add_child(camera)

	camera.current = true
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL

	var light = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -35, 0)
	light.light_energy = 1.4
	add_child(light)

	var environment = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#23134d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.65
	environment.environment = env
	add_child(environment)

	load_profile()
	loading_screen()


func clear_screen():
	for child in ui.get_children():
		child.queue_free()

	for child in world.get_children():
		child.queue_free()

	fighters.clear()
	bullets.clear()
	obstacles.clear()

	player = null
	preview = null

	move_input = Vector2.ZERO
	aim_input = Vector2.ZERO
	move_finger = -1
	aim_finger = -1


func save_profile():
	var config = ConfigFile.new()

	config.set_value("profile", "cups", trophies)
	config.set_value("profile", "pro", pro_rank)
	config.set_value("profile", "games", ranked_games)

	config.save("user://profile.cfg")


func load_profile():
	var config = ConfigFile.new()

	if config.load("user://profile.cfg") == OK:
		trophies = config.get_value("profile", "cups", 86063)
		pro_rank = config.get_value("profile", "pro", false)
		ranked_games = config.get_value("profile", "games", 0)


func label_ui(txt, pos, dimensions, font_size = 30):
	var l = Label.new()

	l.text = txt
	l.position = pos
	l.size = dimensions

	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 7)

	l.mouse_filter = Control.MOUSE_FILTER_IGNORE

	ui.add_child(l)
	return l


func button_ui(txt, pos, dimensions, color, action):
	var b = Button.new()

	b.text = txt
	b.position = pos
	b.size = dimensions

	var style = StyleBoxFlat.new()
	style.bg_color = color

	style.set_corner_radius_all(15)
	style.set_border_width_all(4)
	style.border_color = Color("#130f27")
	style.shadow_size = 6

	b.add_theme_stylebox_override("normal", style)
	b.add_theme_stylebox_override("hover", style)

	var pressed_style = style.duplicate()
	pressed_style.bg_color = color.darkened(0.2)

	b.add_theme_stylebox_override("pressed", pressed_style)
	b.add_theme_font_size_override("font_size", 25)

	b.add_theme_color_override("font_outline_color", Color.BLACK)
	b.add_theme_constant_override("outline_size", 5)

	b.pressed.connect(action)

	ui.add_child(b)
	return b


func panel_ui(pos, dimensions, color):
	var r = ColorRect.new()

	r.position = pos
	r.size = dimensions
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE

	ui.add_child(r)
	return r


func loading_screen():
	state = "loading"
	clear_screen()

	panel_ui(Vector2.ZERO, Vector2(1280, 720), Color("#241057"))

	var logo = label_ui("NOVA BRAWL", Vector2(140, 165), Vector2(1000, 200), 100)
	logo.modulate = gold
	logo.pivot_offset = logo.size / 2
	logo.scale = Vector2(0.3, 0.3)

	var tween = create_tween()
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(logo, "scale", Vector2.ONE, 0.8)

	var bar = ProgressBar.new()
	bar.position = Vector2(340, 530)
	bar.size = Vector2(600, 40)
	bar.value = 0
	ui.add_child(bar)

	label_ui("Загрузка игры...", Vector2(390, 460), Vector2(500, 60))

	var loading = create_tween()
	loading.tween_property(bar, "value", 100.0, 2.5)
	loading.tween_callback(lobby)


func lobby():
	state = "lobby"
	clear_screen()

	camera.size = 7.5
	camera.position = Vector3(0, 3.5, 9)
	camera.look_at(Vector3(0, 1.4, 0))

	box(world, Vector3(0, -0.2, 0), Vector3(30, 0.4, 25), Color("#733eb2"))

	for i in range(12):
		box(
			world,
			Vector3(randf_range(-7, 7), 1.2, -4),
			Vector3(0.8, randf_range(1, 5), 0.8),
			Color("#ad65d9")
		)

	preview = create_robot(Vector3.ZERO, Color("#25ceff"))
	preview.scale = Vector3.ONE * 1.65

	label_ui(nickname + "  |  Ур. 63", Vector2(20, 10), Vector2(300, 55), 25)
	label_ui("Кубки: " + str(trophies), Vector2(315, 10), Vector2(260, 55), 25)
	label_ui("Монеты: %d    Гемы: %d" % [coins, gems], Vector2(700, 10), Vector2(560, 55), 24)

	var rank_text = "PRO ЛИГА" if pro_rank else "БРОНЗА III"
	var rank = label_ui(rank_text, Vector2(450, 78), Vector2(380, 60), 35)
	rank.modulate = gold

	button_ui("ПРОФИЛЬ", Vector2(30, 180), Vector2(220, 80), purple, profile_screen)
	button_ui("РЕЖИМЫ", Vector2(30, 285), Vector2(220, 80), blue, modes_screen)
	button_ui("РАНГОВЫЙ БОЙ", Vector2(965, 180), Vector2(285, 85), purple, ranked_screen)

	label_ui("ИСКРА  •  УРОВЕНЬ 11", Vector2(390, 505), Vector2(500, 65), 30)

	button_ui(mode, Vector2(390, 600), Vector2(410, 90), Color("#33365c"), modes_screen)
	button_ui("ИГРАТЬ", Vector2(930, 575), Vector2(320, 115), gold, versus_screen)


func profile_screen():
	state = "profile"
	clear_screen()

	var rank = "PRO" if pro_rank else "БРОНЗА III"
	label_ui("ПРОФИЛЬ", Vector2(340, 30), Vector2(600, 90), 50)

	var info = (
		nickname +
		"\nУровень: 63" +
		"\nКубки: " + str(trophies) +
		"\nГемы: " + str(gems) +
		"\nМонеты: " + str(coins) +
		"\nБлинги: " + str(bling) +
		"\nОчки силы: " + str(power_points) +
		"\nРанговые матчи: " + str(ranked_games) +
		"\nРанг: " + rank
	)

	label_ui(info, Vector2(300, 130), Vector2(680, 470), 32)
	button_ui("НАЗАД", Vector2(25, 25), Vector2(180, 70), blue, lobby)


func modes_screen():
	state = "modes"
	clear_screen()

	label_ui("ВЫБОР РЕЖИМА", Vector2(300, 30), Vector2(680, 90), 46)

	button_ui("КОМАНДНЫЙ БОЙ\n3 НА 3", Vector2(60, 200), Vector2(350, 290), Color("#e75457"), select_mode.bind("Командный бой"))
	button_ui("ГОРЯЧАЯ ЗОНА\n3 НА 3", Vector2(465, 200), Vector2(350, 290), Color("#e48228"), select_mode.bind("Горячая зона"))
	button_ui("РАНГОВЫЙ БОЙ\nPRO ЛИГА", Vector2(870, 200), Vector2(350, 290), purple, ranked_screen)
	button_ui("НАЗАД", Vector2(30, 600), Vector2(200, 80), blue, lobby)


func select_mode(selected):
	mode = selected
	lobby()


func ranked_screen():
	state = "ranked"
	clear_screen()

	panel_ui(Vector2.ZERO, Vector2(1280, 720), Color("#171526"))
	label_ui("РАНГОВЫЙ БОЙ", Vector2(240, 30), Vector2(800, 90), 48)

	var emblem = label_ui("PRO" if pro_rank else "III", Vector2(390, 150), Vector2(500, 230), 135)
	emblem.modulate = gold

	var title = "ПРОФЕССИОНАЛЬНАЯ ЛИГА" if pro_rank else "БРОНЗА III"
	label_ui(title, Vector2(90, 390), Vector2(1100, 90), 45)

	var hint = "Высшая лига достигнута!" if pro_rank else "Сыграй 1 матч, чтобы получить PRO!"
	label_ui(hint, Vector2(190, 475), Vector2(900, 65), 30)

	button_ui("ИГРАТЬ", Vector2(920, 575), Vector2(330, 110), gold, start_ranked)
	button_ui("НАЗАД", Vector2(25, 25), Vector2(170, 70), blue, lobby)


func start_ranked():
	mode = "Ранговый бой"
	versus_screen()


func versus_screen():
	state = "versus"
	clear_screen()

	var enemies = ["Вулкан", "Титан", "Разряд"]
	var allies = ["Фантом", "Вега", nickname]

	for i in range(3):
		var x = 90 + i * 375
		panel_ui(Vector2(x, 55), Vector2(350, 215), red.darkened(0.25))
		label_ui(enemies[i], Vector2(x, 55), Vector2(350, 215), 35)

		panel_ui(Vector2(x, 430), Vector2(350, 215), blue.darkened(0.2))
		label_ui(allies[i], Vector2(x, 430), Vector2(350, 215), 35)

	var countdown = label_ui("VS", Vector2(390, 280), Vector2(500, 130), 65)

	for i in [3, 2, 1]:
		countdown.text = "VS  •  " + str(i)
		await get_tree().create_timer(1.0).timeout

	start_match()


func box(parent, pos, dimensions, color):
	var mesh_instance = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = dimensions

	var material = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material

	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	parent.add_child(mesh_instance)
	return mesh_instance


func sphere(parent, pos, radius, color):
	var n = MeshInstance3D.new()
	var mesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	mesh.radial_segments = 16
	mesh.rings = 8

	var material = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material

	n.mesh = mesh
	n.position = pos
	parent.add_child(n)
	return n


func create_robot(pos, color):
	var robot = Node3D.new()
	world.add_child(robot)
	robot.position = pos

	sphere(robot, Vector3(0, 1.35, 0), 0.54, color)
	box(robot, Vector3(0, 0.72, 0), Vector3(0.78, 0.8, 0.65), color)
	box(robot, Vector3(0, 1.38, 0.43), Vector3(0.8, 0.3, 0.18), Color("#10172e"))

	for side in [-1, 1]:
		sphere(robot, Vector3(side * 0.18, 1.4, 0.54), 0.08, Color("#aaffff"))
		box(robot, Vector3(side * 0.24, 0.22, 0), Vector3(0.32, 0.44, 0.5), Color("#222340"))
		sphere(robot, Vector3(side * 0.53, 0.82, 0), 0.23, color.darkened(0.2))

	box(robot, Vector3(0.53, 0.85, 0.42), Vector3(0.32, 0.32, 0.9), Color("#252b48"))
	return robot


func start_match():
	clear_screen()

	state = "battle"
	match_time = 90.0
	score = [0.0, 0.0]

	camera.size = 22
	camera.position = Vector3(0, 26, 16)
	camera.look_at(Vector3.ZERO)

	box(world, Vector3(0, -0.25, 0), Vector3(32, 0.5, 22), Color("#329856"))

	for i in range(-5, 6):
		box(world, Vector3(0, 0.002, i * 2), Vector3(32, 0.01, 0.95), Color("#3ba361"))

	if mode == "Горячая зона":
		var zone = sphere(world, Vector3.ZERO, 3.2, Color("#f7b838"))
		zone.scale.y = 0.015

	for x in [-8, 8]:
		for z in [-4, 4]:
			var p = Vector3(x, 0.7, z)
			box(world, p, Vector3(3, 1.4, 2), Color("#f69531"))
			obstacles.append(Rect2(x - 1.5, z - 1, 3, 2))

	spawn_fighter(nickname, 0, Vector3(0, 0, 7), true)
	spawn_fighter("Вега", 0, Vector3(-4, 0, 7), false)
	spawn_fighter("Фантом", 0, Vector3(4, 0, 7), false)

	spawn_fighter("Титан", 1, Vector3(0, 0, -7), false)
	spawn_fighter("Вулкан", 1, Vector3(-4, 0, -7), false)
	spawn_fighter("Разряд", 1, Vector3(4, 0, -7), false)

	hud = label_ui("", Vector2(290, 12), Vector2(700, 70), 35)
	make_joysticks()


func spawn_fighter(title, team, pos, is_player):
	var color = blue if team == 0 else red
	if is_player:
		color = Color("#63ed45")

	var model = create_robot(pos, color)
	var hp_label = Label3D.new()
	hp_label.position = Vector3(0, 2.4, 0)
	hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hp_label.font_size = 42
	hp_label.outline_size = 12
	hp_label.pixel_size = 0.011
	hp_label.modulate = color.lightened(0.35)
	model.add_child(hp_label)

	var fighter = {
		"title": title,
		"team": team,
		"node": model,
		"hp_label": hp_label,
		"hp": 6000,
		"spawn": pos,
		"cooldown": 0.0,
		"respawn": 0.0,
		"human": is_player
	}

	fighters.append(fighter)
	if is_player:
		player = fighter


func make_joysticks():
	move_knob = joystick(Vector2(170, 550), Color(0.1, 0.5, 1, 0.55))
	aim_knob = joystick(Vector2(1110, 550), Color(1, 0.15, 0.2, 0.55))


func joystick(center, color):
	var base = Panel.new()
	base.size = Vector2(170, 170)
	base.position = center - Vector2(85, 85)

	var s = StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(85)

	base.add_theme_stylebox_override("panel", s)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(base)

	var knob = Panel.new()
	knob.size = Vector2(74, 74)
	knob.position = center - Vector2(37, 37)

	var ks = StyleBoxFlat.new()
	ks.bg_color = color.lightened(0.35)
	ks.set_corner_radius_all(37)

	knob.add_theme_stylebox_override("panel", ks)
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(knob)
	return knob


func _input(event):
	if state != "battle":
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < 640 and move_finger == -1:
				move_finger = event.index
				move_origin = event.position
			elif event.position.x >= 640 and aim_finger == -1:
				aim_finger = event.index
				aim_origin = event.position
		else:
			if event.index == move_finger:
				move_finger = -1
				move_input = Vector2.ZERO
			if event.index == aim_finger:
				aim_finger = -1
				aim_input = Vector2.ZERO

	if event is InputEventScreenDrag:
		if event.index == move_finger:
			move_input = ((event.position - move_origin) / 60.0).limit_length(1)
		if event.index == aim_finger:
			aim_input = ((event.position - aim_origin) / 60.0).limit_length(1)


func _process(delta):
	if state == "lobby" and is_instance_valid(preview):
		var t = Time.get_ticks_msec() / 1000.0
		preview.rotation.y = sin(t) * 0.4
		preview.position.y = abs(sin(t * 2)) * 0.08

	if state != "battle":
		return

	match_time -= delta

	move_knob.position = Vector2(133, 513) + move_input * 52
	aim_knob.position = Vector2(1073, 513) + aim_input * 52

	for fighter in fighters:
		update_fighter(fighter, delta)

	update_bullets(delta)

	if mode == "Горячая зона":
		update_zone(delta)

	hud.text = "%d     |     %02d:%02d     |     %d" % [
		int(score[0]),
		int(max(match_time, 0) / 60),
		int(max(match_time, 0)) % 60,
		int(score[1])
	]

	var limit = 100 if mode == "Горячая зона" else 10
	if match_time <= 0 or max(score[0], score[1]) >= limit:
		finish_match()


func nearest_enemy(fighter):
	var target = null
	var best = INF

	for other in fighters:
		if other.team == fighter.team or other.hp <= 0:
			continue
		var distance = fighter.node.position.distance_to(other.node.position)
		if distance < best:
			best = distance
			target = other

	return target


func blocked(pos, margin):
	for obstacle in obstacles:
		if obstacle.grow(margin).has_point(Vector2(pos.x, pos.z)):
			return true
	return false


func move_fighter(f, direction, delta, speed):
	var pos = f.node.position
	var next = pos + direction * speed * delta

	next.x = clamp(next.x, -15.3, 15.3)
	next.z = clamp(next.z, -10.3, 10.3)

	if not blocked(Vector3(next.x, 0, pos.z), 0.48):
		pos.x = next.x
	if not blocked(Vector3(pos.x, 0, next.z), 0.48):
		pos.z = next.z

	f.node.position = pos


func update_fighter(f, delta):
	if f.hp <= 0:
		f.respawn -= delta
		if f.respawn <= 0:
			f.hp = 6000
			f.node.position = f.spawn
			f.node.visible = true
		return

	f.cooldown -= delta
	f.hp_label.text = f.title + "\n" + str(f.hp)

	var enemy = nearest_enemy(f)
	var direction = Vector3.ZERO
	var aim = Vector3.ZERO
	var firing = false

	if f.human:
		var keyboard = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		var movement = move_input
		if keyboard.length() > 0:
			movement = keyboard

		direction = Vector3(movement.x, 0, movement.y)

		if aim_input.length() > 0.1:
			aim = Vector3(aim_input.x, 0, aim_input.y).normalized()
			firing = true
		elif aim_finger != -1 or Input.is_key_pressed(KEY_SPACE):
			if enemy != null:
				aim = (enemy.node.position - f.node.position).normalized()
				firing = true

		move_fighter(f, direction, delta, 7.0)

	elif enemy != null:
		var diff = enemy.node.position - f.node.position
		var distance = diff.length()
		aim = diff.normalized()

		if mode == "Горячая зона" and f.node.position.length() > 2:
			direction = -f.node.position.normalized()
		elif distance > 6:
			direction = aim
		else:
			direction = Vector3(-aim.z, 0, aim.x) * sin(Time.get_ticks_msec() / 480.0 + f.spawn.x)

		move_fighter(f, direction, delta, 3.6)

		if distance < 12:
			firing = true
			aim = aim.rotated(Vector3.UP, randf_range(-0.15, 0.15))

	if aim.length() > 0.01:
		f.node.rotation.y = atan2(aim.x, aim.z)
	elif direction.length() > 0.01:
		f.node.rotation.y = atan2(direction.x, direction.z)

	if firing and f.cooldown <= 0:
		shoot(f, aim)
		f.cooldown = 0.29 if f.human else 0.65


func shoot(f, direction):
	var color = blue if f.team == 0 else red
	var projectile = sphere(world, f.node.position + Vector3(0, 0.95, 0), 0.19, color.lightened(0.4))

	bullets.append({
		"node": projectile,
		"team": f.team,
		"velocity": direction * 19.0,
		"life": 0.85,
		"damage": 1500 if f.human else 1000
	})


func update_bullets(delta):
	for i in range(bullets.size() - 1, -1, -1):
		var b = bullets[i]
		b.life -= delta
		b.node.position += b.velocity * delta

		var remove = (b.life <= 0 or blocked(b.node.position, 0.1))

		if not remove:
			for f in fighters:
				if f.team == b.team or f.hp <= 0:
					continue
				var center = f.node.position + Vector3(0, 0.95, 0)
				if b.node.position.distance_to(center) < 0.75:
					f.hp -= b.damage
					if f.hp <= 0:
						f.node.visible = false
						f.respawn = 3.0
						if mode != "Горячая зона":
							score[b.team] += 1
					remove = true
					break

		if remove:
			b.node.queue_free()
			bullets.remove_at(i)


func update_zone(delta):
	var inside = [false, false]
	for f in fighters:
		if f.hp > 0 and f.node.position.length() < 3.2:
			inside[f.team] = true

	if inside[0] and not inside[1]:
		score[0] += delta * 3
	if inside[1] and not inside[0]:
		score[1] += delta * 3


func finish_match():
	state = "result"

	var won = score[0] > score[1]
	var draw = score[0] == score[1]

	var result = "ПОБЕДА!" if won else "ПОРАЖЕНИЕ"
	if draw:
		result = "НИЧЬЯ"

	if won:
		trophies += 8
	elif not draw:
		trophies = max(0, trophies - 3)

	var unlock_pro = false
	if mode == "Ранговый бой":
		ranked_games += 1
		if not pro_rank:
			pro_rank = true
			unlock_pro = true

	save_profile()
	clear_screen()

	var heading = label_ui(result, Vector2(140, 100), Vector2(1000, 150), 75)
	heading.modulate = gold if won else Color.WHITE

	label_ui("%d  :  %d" % [int(score[0]), int(score[1])], Vector2(290, 260), Vector2(700, 110), 65)
	label_ui("Кубки: " + str(trophies), Vector2(290, 400), Vector2(700, 75), 36)

	if unlock_pro:
		await get_tree().create_timer(2.5).timeout
		pro_animation()
	else:
		button_ui("ПРОДОЛЖИТЬ", Vector2(440, 545), Vector2(400, 105), gold, lobby)


func pro_animation():
	state = "promotion"
	clear_screen()

	panel_ui(Vector2.ZERO, Vector2(1280, 720), Color("#100f1b"))

	var heading = label_ui("ПОВЫШЕНИЕ РАНГА!", Vector2(140, 35), Vector2(1000, 90), 50)
	heading.modulate = gold

	var emblem = label_ui("III", Vector2(390, 140), Vector2(500, 280), 150)
	emblem.pivot_offset = emblem.size / 2

	var tween = create_tween()
	tween.tween_property(emblem, "scale", Vector2(1.4, 1.4), 0.7)
	tween.tween_property(emblem, "scale", Vector2(0.03, 0.03), 0.4)
	await tween.finished

	emblem.text = "PRO"
	emblem.modulate = gold

	var flash = panel_ui(Vector2.ZERO, Vector2(1280, 720), Color.WHITE)
	var flash_tween = create_tween()
	flash_tween.tween_property(flash, "modulate:a", 0.0, 0.65)

	var reveal = create_tween()
	reveal.set_trans(Tween.TRANS_BACK)
	reveal.set_ease(Tween.EASE_OUT)
	reveal.tween_property(emblem, "scale", Vector2.ONE, 1.0)

	for i in range(55):
		var particle = panel_ui(
			Vector2(640, 300),
			Vector2(randf_range(4, 13), randf_range(4, 13)),
			gold
		)
		var angle = randf_range(0, TAU)
		var distance = randf_range(160, 700)
		var destination = Vector2(640, 300) + Vector2(cos(angle), sin(angle)) * distance

		var animation = create_tween()
		animation.set_parallel(true)
		animation.tween_property(particle, "position", destination, randf_range(0.8, 2.2))
		animation.tween_property(particle, "modulate:a", 0.0, 2.2)
		animation.tween_property(particle, "rotation", TAU * 2, 2.0)

	await reveal.finished

	var title = label_ui("ПРОФЕССИОНАЛЬНАЯ ЛИГА", Vector2(40, 410), Vector2(1200, 110), 50)
	titl
