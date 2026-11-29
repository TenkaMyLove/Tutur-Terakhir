extends Control

const TYPEWRITER_CPS := 42.0

@onready var _bg: TextureRect = $Background
@onready var _sky_senja: TextureRect = $Background/SkySenja
@onready var _sky_malam: TextureRect = $Background/SkyMalam
@onready var _teras_base: TextureRect = $Background/TerasBase
@onready var _lights_overlay: TextureRect = $Background/LightsOverlay
@onready var _nenek: TextureRect = $Stage/Nenek
@onready var _icons_row: HBoxContainer = $Stage/Icons
@onready var _fg_tint: ColorRect = $ForegroundTint
@onready var _energy_bar: ProgressBar = $HUD/EnergyBar
@onready var _energy_label: Label = $HUD/EnergyLabel
@onready var _word_counter: Label = $HUD/WordCounter
@onready var _trust_label: Label = $HUD/TrustLabel
@onready var _btn_book: Button = $HUD/BtnBook
@onready var _btn_pause: Button = $HUD/BtnPause
@onready var _speaker: Label = $Dialog/Margin/VBox/Speaker
@onready var _dialog_text: RichTextLabel = $Dialog/Margin/VBox/Text
@onready var _dialog_hint: Label = $Dialog/Margin/VBox/Hint
@onready var _questions: VBoxContainer = $Questions
@onready var _quota: Label = $QuestionsHeader/Quota
@onready var _btn_end: Button = $HUD/BtnEnd
@onready var _mode_badge: Label = $HUD/ModeBadge
@onready var _vocab: CanvasLayer = $VocabBook
@onready var _settings: CanvasLayer = $SettingsModal

var _icon_buttons: Dictionary = {} ## word_id -> TextureButton
var _full_bbcode: String = ""
var _visible_chars: int = 0
var _typing: bool = false
var _type_accum: float = 0.0
var _awaiting_advance: bool = false
var _low_energy_warned: bool = false
var _sky_dirty: bool = true
var _last_sky_bucket: int = -1
var _nenek_frame: int = 0
var _nenek_timer: float = 0.0
var _reaction_queue: String = ""
var _prev_highlights: Array = []
var _type_sound_step: int = 0


func _ready() -> void:
	if not GameState.session_active:
		GameState.start_session(GameState.MODE_PENDATANG)
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bg.texture = PixelArt.bg_sky("sore")
	_sky_senja.texture = PixelArt.bg_sky("senja")
	_sky_malam.texture = PixelArt.bg_sky("malam")
	_teras_base.texture = PixelArt.bg_teras_base()
	_lights_overlay.texture = PixelArt.bg_lights_overlay()
	_nenek.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var penutur := GameState.is_penutur()
	_speaker.text = "Nini Wati" if penutur else "Nenek Wati"
	_mode_badge.text = "Mode Penutur" if penutur else "Mode Pendatang"
	if penutur:
		_btn_book.text = "Buku Kata"
		_btn_end.text = "Tuntungakan"
	_apply_panel_style($Dialog)
	_build_icons()
	_on_highlights([])
	_build_question_buttons()
	_btn_book.pressed.connect(_on_open_book)
	_btn_pause.pressed.connect(_on_pause)
	_btn_end.pressed.connect(_on_end_pressed)
	for b in [_btn_book, _btn_pause, _btn_end]:
		b.focus_mode = Control.FOCUS_NONE
		AudioManager.bind_hover_sfx(b)
	_dialog_text.meta_clicked.connect(_on_word_meta)
	# Non-meta clicks bubble from RichTextLabel, meta clicks are accept_event()'d.
	$Dialog.gui_input.connect(_on_dialog_gui_input)
	_vocab.guess_made.connect(_on_guess_reaction)
	_vocab.closed.connect(_on_vocab_closed)
	GameState.energy_changed.connect(_on_energy)
	GameState.trust_changed.connect(_on_trust)
	GameState.words_changed.connect(_on_words)
	GameState.questions_changed.connect(_on_questions)
	GameState.nenek_state_changed.connect(_on_nenek_state)
	GameState.highlight_icons_changed.connect(_on_highlights)
	GameState.session_ended.connect(_on_session_ended)
	_on_energy(GameState.energy)
	_on_trust(GameState.trust, GameState.get_trust_tier())
	_on_words()
	_on_questions(GameState.questions_left)
	_refresh_sky(true)
	AudioManager.play_bgm("bgm_main")
	AudioManager.play_ambience("amb_cricket")
	# Tutorial already played on ApproachScene, begin porch story immediately.
	GameState.tutorial_index = -1
	GameState.begin_story_presentation()
	_show_current_line()


func _process(delta: float) -> void:
	if GameState.session_active and not GameState.paused:
		GameState.tick_energy(delta)
	_refresh_sky(false)
	_animate_nenek(delta)
	if _typing and not GameState.paused:
		var parsed := _dialog_text.get_parsed_text()
		var total := _dialog_text.get_total_character_count()
		_type_accum += delta * TYPEWRITER_CPS * SaveManager.text_scale()
		while _type_accum >= 1.0:
			_type_accum -= 1.0
			_visible_chars += 1
			_dialog_text.visible_characters = _visible_chars
			if _visible_chars <= parsed.length():
				var ch := parsed.substr(_visible_chars - 1, 1)
				if ch != " " and ch != "\n" and ch != "." and ch != ",":
					_type_sound_step += 1
					if _type_sound_step % 3 == 1:
						AudioManager.play_sfx("sfx_blip", randf_range(0.76, 0.88), 0.0)
			if _visible_chars >= total:
				_finish_typing()
				break


func _unhandled_input(event: InputEvent) -> void:
	if _vocab.visible or _settings.visible:
		return
	if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER]):
		_on_advance_pressed()
		get_viewport().set_input_as_handled()


func _on_dialog_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_advance_pressed()



func _build_icons() -> void:
	for c in _icons_row.get_children():
		c.queue_free()
	_icon_buttons.clear()
	for wid in GameData.get_word_ids_for_mode(GameState.mode_id):
		var btn := TextureButton.new()
		btn.custom_minimum_size = Vector2(48, 48)
		btn.ignore_texture_size = true
		btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		btn.texture_normal = PixelArt.icon_for_word(wid, false)
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		btn.tooltip_text = str(GameData.get_word(wid).get("form", wid))
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(_on_icon_pressed.bind(wid))
		AudioManager.bind_hover_sfx(btn)
		_icons_row.add_child(btn)
		_icon_buttons[wid] = btn


func _build_question_buttons() -> void:
	for c in _questions.get_children():
		c.queue_free()
	for q in GameData.questions:
		var btn := Button.new()
		btn.text = str(q.get("label", "?"))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 52)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 18)
		btn.focus_mode = Control.FOCUS_NONE
		var qid: String = str(q.get("id", ""))
		btn.pressed.connect(_on_question.bind(qid))
		AudioManager.bind_hover_sfx(btn)
		_questions.add_child(btn)


func _show_current_line() -> void:
	if _reaction_queue != "":
		_present_text(_reaction_queue, false)
		_reaction_queue = ""
		GameState.in_reaction = true
		return
	if GameState.story_complete and GameState.tutorial_index < 0:
		var end_msg := "Kisah Nini sudah sampai ka hujung, Cu. Masih ada waktu gasan manabak kata di buku… atawa tuntungakan sasi matan tumbul di atas." if GameState.is_penutur() else "Cerita Nenek sudah sampai ujung, Nak. Masih ada waktu untuk menebak kata di buku… atau akhiri sesi dari tombol di atas."
		_present_text(end_msg, false)
		_btn_end.visible = true
		GameState.set_nenek_state("tired")
		return
	var raw := GameState.current_line_text()
	if raw.is_empty():
		return
	_present_text(raw, true)
	_btn_end.visible = GameState.story_complete


func _present_text(raw: String, parse_tags: bool) -> void:
	var discovered := PackedStringArray()
	for wid in GameState.vocab.keys():
		if GameState.vocab[wid]["status"] != GameState.WordStatus.UNDISCOVERED:
			discovered.append(wid)
	if parse_tags:
		_full_bbcode = TextParser.to_bbcode(raw, discovered)
	else:
		_full_bbcode = raw
	_dialog_text.clear()
	_dialog_text.append_text(_full_bbcode)
	_dialog_text.visible_characters = 0
	_visible_chars = 0
	_type_sound_step = 0
	_typing = true
	_type_accum = 0.0
	_awaiting_advance = false
	_dialog_hint.text = "Klik / Spasi gasan malakas" if GameState.is_penutur() else "Klik / Spasi untuk percepat"
	var scale := SaveManager.text_scale()
	_dialog_text.add_theme_font_size_override("normal_font_size", int(22 * scale))


func _finish_typing() -> void:
	_typing = false
	_dialog_text.visible_characters = -1
	_awaiting_advance = true
	_dialog_hint.text = "Klik / Spasi gasan tarus" if GameState.is_penutur() else "Klik / Spasi untuk lanjut"


func _on_advance_pressed() -> void:
	if _vocab.visible or _settings.visible:
		return
	if not GameState.session_active and GameState.ending_id != "":
		return
	AudioManager.play_sfx("sfx_click")
	if _typing:
		_finish_typing()
		return
	if not _awaiting_advance:
		return
	_awaiting_advance = false
	if GameState.in_reaction:
		GameState.in_reaction = false
		if GameState.energy <= float(GameData.config.get("energy", {}).get("lowThreshold", 25)):
			GameState.set_nenek_state("tired")
		elif GameState.tutorial_index < 0 and not GameState.story_complete:
			var data := GameState.current_line_data()
			var g: String
			if GameState.is_akamsi() and data.has("gesture_akamsi"):
				g = str(data.get("gesture_akamsi", "talk"))
			else:
				g = str(data.get("gesture", "talk"))
			GameState.set_nenek_state(g if g != "" else "idle")
		else:
			GameState.set_nenek_state("idle")
		_show_current_line()
		return
	if GameState.story_complete:
		_show_current_line()
		return
	var advanced := GameState.advance_story()
	if advanced or GameState.story_complete:
		_show_current_line()
	else:
		_show_current_line()


func _on_word_meta(meta: Variant) -> void:
	var wid := str(meta)
	GameState.set_active_word(wid)
	AudioManager.play_sfx("sfx_click")
	_vocab.open(wid)


func _on_icon_pressed(word_id: String) -> void:
	if GameState.vocab.get(word_id, {}).get("status", GameState.WordStatus.UNDISCOVERED) == GameState.WordStatus.UNDISCOVERED:
		return
	GameState.set_active_word(word_id)
	AudioManager.play_sfx("sfx_click")


func _on_question(question_id: String) -> void:
	if GameState.paused or not GameState.session_active:
		return
	var answer := GameState.ask_question(question_id)
	if answer.is_empty():
		return
	if question_id == "q_show" and PixelArt.WORD_ACT_MAP.has(GameState.active_word_id):
		GameState.set_nenek_state("act")
	else:
		GameState.set_nenek_state("talk")
	_reaction_queue = answer
	# Interrupt current wait and show answer
	GameState.in_reaction = false
	_show_current_line()


func _on_open_book() -> void:
	AudioManager.play_sfx("sfx_click")
	_vocab.open(GameState.active_word_id)


func _on_pause() -> void:
	AudioManager.play_sfx("sfx_click")
	_settings.open(true)


func _on_end_pressed() -> void:
	AudioManager.play_sfx("sfx_click")
	GameState.request_end_session()


func _on_guess_reaction(_word_id: String, reaction: String) -> void:
	_reaction_queue = reaction
	# Will show when book closes or immediately if still open, queue for after close
	_on_words()


func _on_vocab_closed() -> void:
	if _reaction_queue != "":
		_show_current_line()
	_on_words()


func _on_energy(value: float) -> void:
	_energy_bar.max_value = float(GameData.config.get("energy", {}).get("max", 100))
	_energy_bar.value = value
	_energy_label.text = ("Tanaga %d" if GameState.is_penutur() else "Energi %d") % int(ceil(value))
	var low := float(GameData.config.get("energy", {}).get("lowThreshold", 25))
	if value <= low:
		_energy_bar.modulate = Color(1.0, 0.45 + 0.2 * sin(Time.get_ticks_msec() * 0.01), 0.35)
		if not _low_energy_warned and GameState.session_active:
			_low_energy_warned = true
			_reaction_queue = GameState.get_low_energy_line()
			GameState.set_nenek_state("tired")
			AudioManager.play_sfx("sfx_wrong", 0.65, -7.0)
	else:
		_energy_bar.modulate = Color.WHITE
	# Rebuild sky only when energy crosses ~5% buckets (web-friendly).
	var bucket := int(value / 5.0)
	if bucket != _last_sky_bucket:
		_last_sky_bucket = bucket
		_sky_dirty = true


func _on_trust(value: int, tier: String) -> void:
	_trust_label.text = ("Kaparcayaan: %s (%d)" if GameState.is_penutur() else "Kepercayaan: %s (%d)") % [tier, value]
	match tier:
		"Percaya", "Parcaya":
			_trust_label.add_theme_color_override("font_color", Color("9adf8a"))
		"Ragu":
			_trust_label.add_theme_color_override("font_color", Color("e0c060"))
		_:
			_trust_label.add_theme_color_override("font_color", Color("e08070"))


func _on_words() -> void:
	var need := int(GameData.config.get("game", {}).get("winThreshold", 15))
	var got := GameState.get_correct_count()
	_word_counter.text = "%d/%d" % [got, need]
	if got >= need:
		_word_counter.add_theme_color_override("font_color", Color("9adf8a"))
	else:
		_word_counter.add_theme_color_override("font_color", Color("f5e6c8"))


func _on_questions(remaining: int) -> void:
	var max_q: int = int(GameData.config.get("game", {}).get("questionsPerSession", 6))
	_quota.text = ("Patakunan %d/%d" if GameState.is_penutur() else "Pertanyaan %d/%d") % [remaining, max_q]
	for btn in _questions.get_children():
		if btn is Button:
			btn.disabled = remaining <= 0 or not GameState.session_active


func _on_nenek_state(state: String) -> void:
	_nenek.texture = PixelArt.nenek_frame(state, _nenek_frame, GameState.active_word_id)


func _on_highlights(icon_ids: Array) -> void:
	var newly_highlighted := false
	for wid in icon_ids:
		if not (wid in _prev_highlights):
			newly_highlighted = true
			break
	if newly_highlighted and not icon_ids.is_empty():
		AudioManager.play_sfx("sfx_hover", 1.25, -4.0)
	_prev_highlights = icon_ids.duplicate()
	for wid in _icon_buttons.keys():
		var btn: TextureButton = _icon_buttons[wid]
		var hl: bool = wid in icon_ids
		btn.texture_normal = PixelArt.icon_for_word(wid, hl)
		btn.modulate = Color.WHITE if hl else Color(0.82, 0.78, 0.75, 0.88)


func _animate_nenek(delta: float) -> void:
	_nenek_timer += delta
	if _nenek_timer >= 0.28:
		_nenek_timer = 0.0
		_nenek_frame = (_nenek_frame + 1) % 8
		_nenek.texture = PixelArt.nenek_frame(GameState.nenek_state, _nenek_frame, GameState.active_word_id)


func _refresh_sky(force: bool) -> void:
	var low := float(GameData.config.get("energy", {}).get("lowThreshold", 25))
	if GameState.energy <= low:
		_energy_bar.modulate = Color(1.0, 0.45 + 0.2 * sin(Time.get_ticks_msec() * 0.01), 0.35)
	if not force and not _sky_dirty:
		return
	_sky_dirty = false
	var max_e := float(GameData.config.get("energy", {}).get("max", 100))
	var t := 1.0 - clampf(GameState.energy / max_e, 0.0, 1.0)
	t = pow(t, 0.85)
	_sky_senja.modulate.a = clampf(t * 2.0, 0.0, 1.0)
	_sky_malam.modulate.a = clampf((t - 0.45) / 0.55, 0.0, 1.0)
	_teras_base.modulate = Color.WHITE.lerp(Color(0.62, 0.58, 0.72, 1.0), t)
	_lights_overlay.modulate.a = clampf(t * 1.4, 0.0, 1.0)
	if _fg_tint:
		_fg_tint.color = Color(0.25, 0.1, 0.35, t * 0.16)


func _on_session_ended(_ending_id: String) -> void:
	await get_tree().create_timer(0.35).timeout
	get_tree().change_scene_to_file("res://scenes/ending/EndingScreen.tscn")


func _apply_panel_style(panel: PanelContainer) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.1, 0.08, 0.92)
	sb.border_color = Color(0.72, 0.5, 0.28, 1)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", sb)
