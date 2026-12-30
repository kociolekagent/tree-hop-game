extends Node2D

const W := 960.0
const H := 540.0
const GRAVITY := 1100.0
const JUMP_POWER := -660.0
const PLAYER_SPEED := 300.0
const PLATFORM_W := 122.0
const PLATFORM_H := 18.0

var player := Vector2(220, 390)
var velocity := Vector2.ZERO
var camera_y := 0.0
var highest_y := 430.0
var score := 0
var best := 0
var game_started := false
var game_over := false
var landed := false
var platforms: Array[Dictionary] = []
var frogs: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var robot_texture: Texture2D
var jump_hint := 0.0
var time_alive := 0.0

func _ready() -> void:
	rng.seed = 78321
	robot_texture = load("res://assets/robot.jpg")
	_new_game()
	queue_redraw()

func _new_game() -> void:
	player = Vector2(220, 390)
	velocity = Vector2.ZERO
	camera_y = 0.0
	highest_y = 430.0
	score = 0
	game_over = false
	game_started = false
	# The character starts standing on the first tree. A jump is now explicit.
	landed = true
	time_alive = 0.0
	jump_hint = 0.0
	platforms.clear()
	frogs.clear()
	platforms.append({"pos": Vector2(220, 445), "kind": 0, "seed": 1})
	var x := 390.0
	# Generate the first target from the starting tree, not 100 px above it.
	var y := 445.0
	for i in 12:
		x = clamp(x + rng.randf_range(-175, 175), 115.0, 845.0)
		# Keep every next tree inside a comfortable jump height.
		y -= rng.randf_range(78, 102)
		platforms.append({"pos": Vector2(x, y), "kind": i % 3, "seed": i + 2})
		if i > 1 and i % 3 == 2:
			frogs.append({"pos": Vector2(rng.randf_range(80, 880), y + 230), "speed": rng.randf_range(35, 75), "phase": rng.randf_range(0, 6.28)})

func _process(delta: float) -> void:
	if game_started and not game_over:
		time_alive += delta
		_update_game(delta)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		_new_game()
		return
	if event.is_action_pressed("jump"):
		if game_over:
			_new_game()
		else:
			game_started = true
			if landed:
				velocity.y = JUMP_POWER
				landed = false

func _update_game(delta: float) -> void:
	var axis := Input.get_axis("move_left", "move_right")
	velocity.x = move_toward(velocity.x, axis * PLAYER_SPEED, 1600.0 * delta)
	if not landed:
		velocity.y += GRAVITY * delta
	var previous_bottom := player.y + 38.0
	if not landed:
		player += velocity * delta
	player.x = wrapf(player.x, 70.0, W - 70.0)
	if landed:
		velocity.y = 0.0
	else:
		landed = false
	for p in platforms:
		var top: float = p.pos.y
		if velocity.y >= 0 and previous_bottom <= top + 5.0 and player.y + 38.0 >= top and player.y + 38.0 <= top + 24.0 and abs(player.x - p.pos.x) < PLATFORM_W * 0.5 + 32.0:
			player.y = top - 38.0
			velocity.y = 0.0
			landed = true
			score = maxi(score, int((430.0 - top) / 10.0))
			game_started = true
	for frog in frogs:
		frog.pos.x += frog.speed * delta
		frog.pos.x = wrapf(frog.pos.x, 45.0, W - 45.0)
		frog.phase += delta * 4.0
		if player.distance_to(frog.pos) < 43.0 and frog.pos.y > player.y - 20.0:
			game_over = true
			best = maxi(best, score)
	# Keep the climber in the lower-middle of the screen while ascending.
	# The old 180 px threshold made the camera wait until the character was
	# almost off-screen, especially during the first few jumps.
	if player.y < camera_y + 300.0:
		camera_y = player.y - 300.0
		_generate_more()
	if player.y > camera_y + H + 100.0:
		game_over = true
		best = maxi(best, score)

func _generate_more() -> void:
	var top_y := camera_y - 40.0
	var last_x := 500.0
	for p in platforms:
		if p.pos.y < top_y + 400.0:
			last_x = p.pos.x
	while top_y > highest_y - 900.0:
		last_x = clamp(last_x + rng.randf_range(-150, 150), 105.0, 855.0)
		highest_y -= rng.randf_range(78, 102)
		platforms.append({"pos": Vector2(last_x, highest_y), "kind": rng.randi_range(0, 2), "seed": rng.randi()})
		if platforms.size() % 3 == 0:
			frogs.append({"pos": Vector2(rng.randf_range(60, 900), highest_y + 235), "speed": rng.randf_range(40, 90), "phase": rng.randf_range(0, 6.28)})

func _world_y(y: float) -> float:
	return y - camera_y

func _draw() -> void:
	_draw_background()
	for p in platforms:
		var screen_y := _world_y(p.pos.y)
		if screen_y > -50 and screen_y < H + 50:
			_draw_tree(p.pos.x, screen_y, int(p.kind), int(p.seed))
	for frog in frogs:
		var fy := _world_y(frog.pos.y)
		if fy > -40 and fy < H + 40:
			_draw_frog(frog.pos.x, fy, frog.phase)
	_draw_player(Vector2(player.x, _world_y(player.y)))
	_draw_ui()

func _draw_background() -> void:
	draw_rect(Rect2(0, 0, W, H), Color("#081d2b"))
	for i in 9:
		var yy := float(i * 72) - fmod(camera_y * 0.10, 72.0)
		draw_circle(Vector2(100 + i * 120, yy + 40), 85, Color(0.05, 0.20, 0.25, 0.33))
		draw_circle(Vector2(850 - i * 95, yy + 80), 110, Color(0.10, 0.31, 0.30, 0.18))
	for i in 18:
		var x := float((i * 97) % 950)
		var y := float((i * 53) % 520)
		draw_circle(Vector2(x, y), 1.8 + (i % 3), Color("#8ee6b1"))
	# moon
	draw_circle(Vector2(830, 88), 39, Color("#f9d77e"))
	draw_circle(Vector2(815, 76), 39, Color("#081d2b"))
	# swamp at bottom
	draw_rect(Rect2(0, H - 33, W, 33), Color("#06141c"))
	for i in 24:
		var sx := float(i * 43)
		draw_line(Vector2(sx, H - 10), Vector2(sx + 8, H - 28 - (i % 3) * 4), Color("#285c4b"), 2)

func _draw_tree(x: float, y: float, kind: int, seed: int) -> void:
	var trunk := Color("#6b3b2b") if kind != 2 else Color("#4e3029")
	draw_polygon(PackedVector2Array([Vector2(x - 24, y + 7), Vector2(x - 13, y - 28), Vector2(x + 13, y - 28), Vector2(x + 26, y + 7)]), PackedColorArray([trunk]))
	draw_rect(Rect2(x - 63, y - 5, 126, 16), Color("#c77d45"), true)
	draw_rect(Rect2(x - 58, y - 5, 116, 5), Color("#f2b35f"), true)
	draw_circle(Vector2(x - 47, y - 19), 27, Color("#176b5b"))
	draw_circle(Vector2(x + 45, y - 21), 30, Color("#1e8061"))
	draw_circle(Vector2(x, y - 41), 34, Color("#23906a"))
	draw_circle(Vector2(x - 13, y - 51), 12, Color("#59bd7a"))
	# little leaf highlights
	draw_circle(Vector2(x + 43, y - 32), 5, Color("#7ad28a"))
	draw_circle(Vector2(x - 40, y - 32), 4, Color("#82d98e"))

func _draw_frog(x: float, y: float, phase: float) -> void:
	var bob := sin(phase) * 4.0
	_draw_ellipse_custom(Vector2(x, y + 8 + bob), 25, 10, Color(0.05, 0.08, 0.09, 0.55))
	draw_circle(Vector2(x, y + bob), 18, Color("#c64d58"))
	draw_circle(Vector2(x - 11, y - 12 + bob), 8, Color("#de6a5a"))
	draw_circle(Vector2(x + 11, y - 12 + bob), 8, Color("#de6a5a"))
	draw_circle(Vector2(x - 11, y - 13 + bob), 3, Color("#171a26"))
	draw_circle(Vector2(x + 11, y - 13 + bob), 3, Color("#171a26"))
	draw_line(Vector2(x - 8, y + 7 + bob), Vector2(x + 8, y + 7 + bob), Color("#581f32"), 3)

func _draw_ellipse_custom(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		points.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(points, color)

func _draw_player(pos: Vector2) -> void:
	draw_circle(pos + Vector2(0, 31), 27, Color(0.02, 0.05, 0.07, 0.5))
	if robot_texture:
		# The photo's central crop keeps the hand-built robot recognizable in-game.
		draw_texture_rect_region(robot_texture, Rect2(pos.x - 35, pos.y - 44, 70, 88), Rect2(190, 250, 430, 620))
	else:
		draw_circle(pos, 27, Color("#df4b43"))
	# outline and eye glow make the character readable at game scale
	draw_arc(pos + Vector2(0, 0), 35, 0, TAU, 28, Color("#f6d47c"), 2.0)
	draw_circle(pos + Vector2(-10, -9), 4, Color("#fff0a8"))
	draw_circle(pos + Vector2(10, -9), 4, Color("#fff0a8"))

func _draw_ui() -> void:
	draw_rect(Rect2(22, 18, 245, 70), Color(0.02, 0.07, 0.11, 0.84), true)
	draw_string(ThemeDB.fallback_font, Vector2(40, 47), "TREE HOP", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("#f9d77e"))
	draw_string(ThemeDB.fallback_font, Vector2(40, 72), "WYNIK  %03d    REKORD  %03d" % [score, best], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#b9e8d0"))
	draw_string(ThemeDB.fallback_font, Vector2(720, 35), "A / D  steruj", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#b9e8d0"))
	draw_string(ThemeDB.fallback_font, Vector2(720, 56), "SPACJA  skok", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#b9e8d0"))
	if not game_started and not game_over:
		_draw_panel("SKACZ PO DRZEWACH", "Unikaj czerwonych żab w bagnie", "SPACJA / W  —  start")
	elif game_over:
		_draw_panel("KONIEC WYPRAWY", "Żaby dorwały stworka", "SPACJA — zagraj ponownie")

func _draw_panel(title: String, subtitle: String, hint: String) -> void:
	draw_rect(Rect2(235, 182, 490, 180), Color(0.02, 0.08, 0.12, 0.93), true)
	draw_rect(Rect2(235, 182, 490, 180), Color("#e9b65d"), false, 2)
	draw_string(ThemeDB.fallback_font, Vector2(0, 228), title, HORIZONTAL_ALIGNMENT_CENTER, W, 29, Color("#f9d77e"))
	draw_string(ThemeDB.fallback_font, Vector2(0, 268), subtitle, HORIZONTAL_ALIGNMENT_CENTER, W, 17, Color("#b9e8d0"))
	draw_rect(Rect2(348, 296, 264, 38), Color("#1e8061"), true)
	draw_string(ThemeDB.fallback_font, Vector2(0, 321), hint, HORIZONTAL_ALIGNMENT_CENTER, W, 15, Color("#f3fff0"))
