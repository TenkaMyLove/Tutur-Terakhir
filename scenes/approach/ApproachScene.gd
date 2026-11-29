extends Node2D

## Side-scroll approach: spawn on the RIGHT, walk LEFT to Nenek's house.
## Midway: anak memanjat pohon + ibu "Ehh awas kena tegugur".

const WORLD_WIDTH := 1100.0
const GROUND_Y := 280.0
const VIEW_W := 640.0 ## visible world width (1280 / camera zoom 2)
const VIEW_H := 360.0
const PLAYER_SPEED := 72.0
const SPAWN_X := 1040.0
const HOUSE_X := 100.0
const HOUSE_Y := 219.0 ## GROUND_Y - 61.0 (matches stilts resting at GROUND_Y)
const ARRIVE_X := 156.0 ## open glowing porch deck under the pelita lantern beside tungku
const VIGNETTE_X := 620.0
const KID_CLIMB_Y := 34.0 ## offset above ground (lower trunk/branch)
const PLAYER_FOOT_OFFSET := 22.0

@onready var _camera: Camera2D = $Camera2D
@onready var _player: Sprite2D = $World/Player
@onready var _kid: Sprite2D = $World/Kid
@onready var _mother: Sprite2D = $World/Mother
@onready var _tree: Sprite2D = $World/Tree
@onready var _house: Sprite2D = $World/House
@onready var _neighbor: Sprite2D = $World/NeighborHouse
@onready var _bg: Sprite2D = $World/Background
@onready var _decor: Node2D = $World/Decor
@onready var _bubble: PanelContainer = $UI/SpeechBubble
@onready var _bubble_label: Label = $UI/SpeechBubble/Margin/Label
@onready var _hint: Label = $UI/Hint
@onready var _btn_walk: Button = $UI/BtnWalk
@onready var _tutorial: CanvasLayer = $TutorialPopup

var _can_move: bool = false
var _auto_walk: bool = false
var _arrived: bool = false
var _vignette_shown: bool = false
var _anim_t: float = 0.0
var _frame: int = 0
var _bubble_timer: float = 0.0


func _ready() -> void:
	_setup_world()
	_bubble.visible = false
	var penutur := GameState.is_penutur()
	_hint.text = "Panah Kiwa/Kanan atawa A/D gasan bajalan · Spasi: lanjut patunjuk" if penutur else "Panah Kiri/Kanan atau A/D untuk berjalan · Spasi: lanjut tutorial"
	_btn_walk.text = "Bajalan tarus <" if penutur else "Jalan terus <"
	_btn_walk.focus_mode = Control.FOCUS_NONE
	_btn_walk.pressed.connect(_on_walk_pressed)
	AudioManager.bind_hover_sfx(_btn_walk)
	_btn_walk.visible = false
	_player.position = Vector2(SPAWN_X, _surface_y_at(SPAWN_X) - PLAYER_FOOT_OFFSET)
	_player.flip_h = true
	_camera.position = Vector2(clampf(SPAWN_X, VIEW_W * 0.5, WORLD_WIDTH - VIEW_W * 0.5), VIEW_H * 0.5)
	_camera.make_current()
	GameState.paused = true
	_tutorial.finished.connect(_on_tutorial_finished, CONNECT_ONE_SHOT)
	_tutorial.open()
	AudioManager.play_bgm("bgm_main")
	AudioManager.play_ambience("amb_cricket")


func _setup_world() -> void:
	_bg.texture = PixelArt.approach_bg()
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bg.centered = false
	_bg.position = Vector2.ZERO

	_tree.texture = PixelArt.tree_sprite()
	_tree.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tree.centered = true
	_tree.position = Vector2(VIGNETTE_X, GROUND_Y - 75.0)

	_kid.texture = PixelArt.person_sprite("kid", 0)
	_kid.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_kid.centered = true
	_kid.position = Vector2(VIGNETTE_X + 14.0, GROUND_Y - KID_CLIMB_Y)

	_mother.texture = PixelArt.person_sprite("mother", 0)
	_mother.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mother.centered = true
	_mother.position = Vector2(VIGNETTE_X + 46.0, GROUND_Y - 21.0)
	_mother.flip_h = true

	_house.texture = PixelArt.house_far()
	_house.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_house.centered = true
	_house.position = Vector2(HOUSE_X, HOUSE_Y)

	_neighbor.texture = PixelArt.house_neighbor()
	_neighbor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_neighbor.centered = true
	_neighbor.position = Vector2(275.0, GROUND_Y - 48.0)

	_player.texture = PixelArt.person_sprite("player_idle", 0)
	_player.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_player.centered = true

	_spawn_decor()

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.08, 0.06, 0.96)
	sb.border_color = Color(0.95, 0.78, 0.42, 1)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_bubble.add_theme_stylebox_override("panel", sb)
	_bubble.custom_minimum_size = Vector2(380, 60)
	_bubble_label.text = "Ehh awas kena tegugur!"
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_label.add_theme_font_size_override("font_size", 22)
	_bubble_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.8, 1.0))
	_bubble_label.custom_minimum_size = Vector2(340, 32)


func _spawn_decor() -> void:
	for c in _decor.get_children():
		c.queue_free()
	for x in [860.0, 900.0, 940.0, 980.0]:
		var post := Sprite2D.new()
		post.texture = PixelArt.fence_post()
		post.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		post.centered = true
		post.position = Vector2(x, GROUND_Y - 14.0)
		_decor.add_child(post)
	for x in [350.0, 450.0, 740.0, 820.0]:
		var bush := Sprite2D.new()
		bush.texture = PixelArt.bush_sprite()
		bush.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bush.centered = true
		bush.position = Vector2(x, GROUND_Y - 9.0)
		_decor.add_child(bush)


func _on_tutorial_finished() -> void:
	_can_move = true
	GameState.paused = false
	_btn_walk.visible = true
	_hint.text = "Bajalanlah ka kiwa manuju rumah Nini Wati." if GameState.is_penutur() else "Berjalanlah ke kiri menuju rumah Nenek Wati."


func _on_walk_pressed() -> void:
	AudioManager.play_sfx("sfx_click")
	_auto_walk = true


func _process(delta: float) -> void:
	var frame_advanced := false
	_anim_t += delta
	if _anim_t >= 0.24:
		_anim_t = 0.0
		_frame = (_frame + 1) % 4
		frame_advanced = true
		_kid.texture = PixelArt.person_sprite("kid", _frame)
		_kid.position.y = GROUND_Y - KID_CLIMB_Y - (_frame % 2) * 2
		_mother.texture = PixelArt.person_sprite("mother_shout" if _bubble.visible else "mother", _frame)

	if _bubble.visible:
		_bubble_timer -= delta
		_update_bubble_pos()
		if _bubble_timer <= 0.0:
			_bubble.visible = false

	if not _can_move or _arrived:
		_player.texture = PixelArt.person_sprite("player_idle", _frame)
		_camera.position.x = clampf(_player.position.x, VIEW_W * 0.5, WORLD_WIDTH - VIEW_W * 0.5)
		return

	var dir := 0.0
	if _auto_walk:
		dir = -1.0
	else:
		if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
			dir += 1.0
		if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
			dir -= 1.0

	if dir != 0.0:
		_player.position.x = clampf(_player.position.x + dir * PLAYER_SPEED * delta, ARRIVE_X - 4.0, SPAWN_X)
		_player.position.y = _surface_y_at(_player.position.x) - PLAYER_FOOT_OFFSET
		_player.flip_h = dir < 0.0
		_player.texture = PixelArt.person_sprite("player", _frame)
		if frame_advanced and (_frame % 2 == 1):
			AudioManager.play_footstep(_player.position.x < 194.0)
	else:
		_player.position.y = _surface_y_at(_player.position.x) - PLAYER_FOOT_OFFSET
		_player.texture = PixelArt.person_sprite("player_idle", _frame)

	_camera.position = Vector2(clampf(_player.position.x, VIEW_W * 0.5, WORLD_WIDTH - VIEW_W * 0.5), VIEW_H * 0.5)

	if not _vignette_shown and _player.position.x <= VIGNETTE_X + 50.0:
		_show_vignette()

	if _player.position.x <= ARRIVE_X:
		_arrive()


func _show_vignette() -> void:
	_vignette_shown = true
	_bubble_label.text = "Ehh awas kena tegugur!"
	_bubble.visible = true
	_bubble_timer = 4.5
	_bubble.reset_size()
	_update_bubble_pos()
	_hint.text = "Saikung uma maawasi anaknya di puhun…" if GameState.is_penutur() else "Seorang ibu mengawasi anaknya di pohon…"
	AudioManager.play_sfx("sfx_hover", 1.15, -4.0)


func _update_bubble_pos() -> void:
	# Center of mother sprite in canvas space -> place bubble above head
	var screen_pos := _mother.get_global_transform_with_canvas().origin
	var zoom := _camera.zoom.y
	var half_h := 24.0 * zoom
	if _mother.texture:
		half_h = float(_mother.texture.get_height()) * 0.5 * zoom
	var bw := maxf(_bubble.size.x, _bubble.custom_minimum_size.x)
	var bh := maxf(_bubble.size.y, _bubble.custom_minimum_size.y)
	if bw < 8.0:
		bw = 380.0
	if bh < 8.0:
		bh = 60.0
	_bubble.position = screen_pos + Vector2(-bw * 0.5, -half_h - bh - 12.0)


func _surface_y_at(wx: float) -> float:
	## Step-by-step elevation matching house_nenek.png stairs (top-left at 10, 154; deck at 254).
	if wx >= 194.0:
		return GROUND_Y
	if wx >= 189.0:
		return 274.0
	if wx >= 185.0:
		return 269.0
	if wx >= 181.0:
		return 264.0
	if wx >= 176.0:
		return 259.0
	return 254.0


func _arrive() -> void:
	if _arrived:
		return
	_arrived = true
	_can_move = false
	_auto_walk = false
	_btn_walk.visible = false
	_hint.text = "Ikam sampai di palataran rumah Nini…" if GameState.is_penutur() else "Kamu tiba di pelataran rumah Nenek…"
	await get_tree().create_timer(0.8).timeout
	get_tree().change_scene_to_file("res://scenes/game/MainGame.tscn")
