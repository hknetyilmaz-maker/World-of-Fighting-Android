extends Node2D

# Playable proof-of-concept only. Original Acknex MDL/WMB animation and collision
# formats are not yet decoded, so fighters/stage are temporary procedural art.
const FLOOR_Y := 420.0
const PLAYER_SPEED := 250.0
const ATTACK_RANGE := 112.0

var p1 := {"x": 300.0, "hp": 100, "facing": 1, "attack_cd": 0.0, "flash": 0.0}
var cpu := {"x": 660.0, "hp": 100, "facing": -1, "attack_cd": 0.0, "flash": 0.0}
var message := "WORLD OF FIGHTING  |  ANDROID PORT PROTOTYPE"
var game_over := false
var buttons := {}
var hold := {"left": false, "right": false, "jump": false}
var round_time := 99.0

func _ready() -> void:
	_setup_controls()
	get_viewport().size_changed.connect(queue_redraw)

func _setup_controls() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := HBoxContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 20
	panel.offset_top = -92
	panel.offset_right = -20
	panel.offset_bottom = -14
	panel.add_theme_constant_override("separation", 12)
	layer.add_child(panel)
	var left_box := HBoxContainer.new()
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(left_box)
	_add_hold_button(left_box, "◀", "left")
	_add_hold_button(left_box, "▶", "right")
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(spacer)
	var right_box := HBoxContainer.new()
	panel.add_child(right_box)
	_add_hold_button(right_box, "JUMP", "jump")
	_add_action_button(right_box, "PUNCH", _punch)
	_add_action_button(right_box, "KICK", _kick)
	_add_action_button(right_box, "BLOCK", _block)

func _add_hold_button(parent: Control, caption: String, key: String) -> void:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(76, 66)
	b.button_down.connect(func(): hold[key] = true)
	b.button_up.connect(func(): hold[key] = false)
	parent.add_child(b)

func _add_action_button(parent: Control, caption: String, callback: Callable) -> void:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(82, 66)
	b.pressed.connect(callback)
	parent.add_child(b)

func _process(delta: float) -> void:
	if game_over:
		if Input.is_action_just_pressed("ui_accept"):
			_reset_round()
		queue_redraw()
		return
	p1.attack_cd = maxf(0.0, p1.attack_cd - delta)
	cpu.attack_cd = maxf(0.0, cpu.attack_cd - delta)
	p1.flash = maxf(0.0, p1.flash - delta)
	cpu.flash = maxf(0.0, cpu.flash - delta)
	round_time = maxf(0.0, round_time - delta)
	var direction := 0.0
	if hold.left or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A): direction -= 1.0
	if hold.right or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D): direction += 1.0
	p1.x = clampf(p1.x + direction * PLAYER_SPEED * delta, 80.0, 880.0)
	p1.facing = 1 if p1.x < cpu.x else -1
	cpu.facing = -1 if cpu.x > p1.x else 1
	# Lightweight opponent behaviour for the first playable control prototype.
	var gap: float = absf(cpu.x - p1.x)
	if gap > 104.0:
		cpu.x -= signf(cpu.x - p1.x) * 105.0 * delta
	elif cpu.attack_cd <= 0.0 and randf() < delta * 1.1:
		_damage_player(7)
	if Input.is_key_pressed(KEY_J): _punch()
	if Input.is_key_pressed(KEY_K): _kick()
	if hold.jump or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		p1.x = clampf(p1.x + p1.facing * 35.0 * delta, 80.0, 880.0)
	if p1.hp <= 0 or cpu.hp <= 0 or round_time <= 0:
		game_over = true
		message = "YOU WIN" if cpu.hp <= 0 or (p1.hp > cpu.hp and round_time <= 0) else "YOU LOSE"
	queue_redraw()

func _punch() -> void: _attack(8, 0.28)
func _kick() -> void: _attack(13, 0.52)
func _block() -> void: cpu.attack_cd = maxf(cpu.attack_cd, 0.5)

func _attack(damage: int, cooldown: float) -> void:
	if game_over or p1.attack_cd > 0.0: return
	p1.attack_cd = cooldown
	if absf(cpu.x - p1.x) <= ATTACK_RANGE:
		cpu.hp = maxi(0, cpu.hp - damage)
		cpu.flash = 0.16

func _damage_player(amount: int) -> void:
	if game_over: return
	p1.hp = maxi(0, p1.hp - amount)
	p1.flash = 0.16
	cpu.attack_cd = 0.8

func _reset_round() -> void:
	p1.hp = 100; cpu.hp = 100
	p1.x = 300.0; cpu.x = 660.0
	p1.attack_cd = 0.0; cpu.attack_cd = 0.0
	round_time = 99.0; game_over = false
	message = "WORLD OF FIGHTING  |  ANDROID PORT PROTOTYPE"

func _draw() -> void:
	var w := 960.0
	# Temporary arena backdrop, deliberately separate from the original WMB stage.
	draw_rect(Rect2(0, 0, w, 540), Color("171b2b"))
	draw_rect(Rect2(0, 280, w, 140), Color("29384a"))
	for i in range(12):
		draw_line(Vector2(i * 90, 280), Vector2(i * 90 + 100, 420), Color("34485b"), 2.0)
	draw_rect(Rect2(0, FLOOR_Y, w, 120), Color("24202a"))
	draw_line(Vector2(0, FLOOR_Y), Vector2(w, FLOOR_Y), Color("d0a56c"), 4.0)
	_draw_health(40, 34, p1.hp, Color("48c978"))
	_draw_health(600, 34, cpu.hp, Color("e05c59"))
	draw_string(ThemeDB.fallback_font, Vector2(452, 52), str(int(ceil(round_time))), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(40, 88), "PLAYER 1", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(600, 88), "CPU", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	_draw_fighter(p1, Color("38a9e8"), "P1")
	_draw_fighter(cpu, Color("d45b52"), "CPU")
	if game_over:
		draw_rect(Rect2(270, 175, 420, 100), Color(0, 0, 0, 0.78))
		draw_string(ThemeDB.fallback_font, Vector2(390, 235), message, HORIZONTAL_ALIGNMENT_CENTER, 300, 32, Color.WHITE)
		draw_string(ThemeDB.fallback_font, Vector2(370, 260), "Press Enter to restart", HORIZONTAL_ALIGNMENT_CENTER, 300, 15, Color.WHITE)
	else:
		draw_string(ThemeDB.fallback_font, Vector2(18, 520), "Keyboard: A/D or arrows, J punch, K kick", HORIZONTAL_ALIGNMENT_LEFT, 450, 14, Color("c9c9d0"))

func _draw_health(x: float, y: float, hp: int, color: Color) -> void:
	draw_rect(Rect2(x, y, 320, 24), Color("090b12"))
	draw_rect(Rect2(x + 3, y + 3, 314.0 * hp / 100.0, 18), color)

func _draw_fighter(f: Dictionary, color: Color, tag: String) -> void:
	var x: float = f.x
	var tint: Color = Color.WHITE if f.flash > 0 else color
	var dir: float = f.facing
	# Placeholder silhouettes. Replace with decoded Acknex MDL meshes/animations.
	draw_circle(Vector2(x, FLOOR_Y - 116), 25, tint)
	draw_rect(Rect2(x - 22, FLOOR_Y - 90, 44, 64), tint)
	draw_line(Vector2(x - 14, FLOOR_Y - 34), Vector2(x - 23, FLOOR_Y), tint, 12)
	draw_line(Vector2(x + 14, FLOOR_Y - 34), Vector2(x + 23, FLOOR_Y), tint, 12)
	draw_line(Vector2(x + dir * 12, FLOOR_Y - 76), Vector2(x + dir * 48, FLOOR_Y - 58), tint, 10)
	draw_line(Vector2(x - dir * 12, FLOOR_Y - 76), Vector2(x - dir * 40, FLOOR_Y - 57), tint, 10)
	draw_string(ThemeDB.fallback_font, Vector2(x - 22, FLOOR_Y + 22), tag, HORIZONTAL_ALIGNMENT_CENTER, 50, 14, Color.WHITE)
