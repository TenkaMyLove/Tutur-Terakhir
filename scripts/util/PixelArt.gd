class_name PixelArt
extends RefCounted

## Asset loader and AtlasTexture slicer for pre-rendered Aseprite PNG sprites.
## Zero procedural pixel drawing at runtime.

const SPRITES_DIR := "res://assets/sprites/"

const NENEK_SHEET_FRAMES := {
	"idle": ["nenek_idle", 4, 0],
	"talk": ["nenek_talk", 4, 0],
	"happy": ["nenek_happy", 4, 0],
	"correct": ["nenek_correct", 4, 0],
	"tired": ["nenek_tired", 4, 0],
	"greet": ["nenek_greet", 4, 0],
	"sad": ["nenek_sad", 4, 0],
	"listen": ["nenek_listen", 2, 0],
	"sleep": ["nenek_sleep", 4, 0],
	"point_left": ["nenek_gesture_point", 2, 0],
	"point_right": ["nenek_gesture_point", 2, 2],
	"point_down": ["nenek_gesture_point", 2, 4],
}

const WORD_ACT_MAP := {
	"w02": "nenek_act_basasimpun",
	"w04": "nenek_act_maharu",
	"w05": "nenek_act_mamirik",
	"w06": "nenek_act_mamirik",
	"w07": "nenek_act_cirat",
	"w08": "nenek_act_ulastilam",
	"w09": "nenek_act_tapih",
	"w10": "nenek_act_nukar",
	"w11": "nenek_act_sabat",
	"w12": "nenek_act_lading",
	"w13": "nenek_act_haruan",
	"w14": "nenek_act_kadap",
	"w15": "nenek_act_photo_kai",
	"w16": "nenek_act_photo_acil",
	"w17": "nenek_act_bahari",
	"w18": "nenek_act_karindangan",
	"w19": "nenek_act_mahadang",
	"w20": "nenek_act_atung",
	"w21": "nenek_act_gadur",
	"w22": "nenek_act_hawas",
	"w23": "nenek_act_warik",
	"w24": "nenek_act_photo_julak",
	"w25": "nenek_act_dingsanak",
	"w26": "nenek_act_uyuh",
	"w27": "nenek_act_padaringan",
	"w28": "nenek_act_atung",
	"w29": "nenek_act_ambun",
	"w30": "nenek_act_salau",
	"w31": "nenek_act_jukung",
	"w32": "nenek_act_pangayuh",
	"w33": "nenek_act_tanggui",
	"w34": "nenek_act_lukah",
	"w35": "nenek_act_tawing",
	"w36": "nenek_act_tajau",
	"w37": "nenek_act_bapandir",
	"w38": "nenek_act_maunjun",
	"w39": "nenek_act_manapas",
	"w40": "nenek_act_bagawi",
	"w41": "nenek_act_badadas",
	"w42": "nenek_act_tagugur",
	"w43": "nenek_act_ganal",
	"w44": "nenek_act_halui",
	"w45": "nenek_act_baisukan",
	"w46": "nenek_act_kamarian",
	"w47": "nenek_act_kakanakan",
	"w48": "nenek_act_bubuhan",
	"w49": "nenek_act_takurihing",
	"w50": "nenek_act_marista",
}

const WORD_ICON_FALLBACK := {
	"w01": "icon_pelataran", "w02": "icon_basasimpun", "w03": "icon_rinjing", "w04": "icon_maharu", "w05": "icon_panai",
	"w06": "icon_mamirik", "w07": "icon_cirat", "w08": "icon_ulas_tilam", "w09": "icon_tapih", "w10": "icon_nukar",
	"w11": "icon_sabat", "w12": "icon_lading", "w13": "icon_haruan", "w14": "icon_kadap", "w15": "icon_kai",
	"w16": "icon_acil", "w17": "icon_bahari", "w18": "icon_karindangan", "w19": "icon_mahadang", "w20": "icon_himung",
	"w21": "icon_gadur", "w22": "icon_hawas", "w23": "icon_warik", "w24": "icon_julak", "w25": "icon_dingsanak",
	"w26": "icon_uyuh", "w27": "icon_padaringan", "w28": "icon_atung", "w29": "icon_ambun", "w30": "icon_salau",
	"w31": "icon_jukung", "w32": "icon_pangayuh", "w33": "icon_tanggui", "w34": "icon_lukah", "w35": "icon_tawing",
	"w36": "icon_tajau", "w37": "icon_bapandir", "w38": "icon_maunjun", "w39": "icon_manapas", "w40": "icon_bagawi",
	"w41": "icon_badadas", "w42": "icon_tagugur", "w43": "icon_ganal", "w44": "icon_halui", "w45": "icon_baisukan",
	"w46": "icon_kamarian", "w47": "icon_kakanakan", "w48": "icon_bubuhan", "w49": "icon_takurihing", "w50": "icon_marista",
}

static var _cache: Dictionary = {}


static func _tex(rel_path: String) -> Texture2D:
	if _cache.has(rel_path):
		return _cache[rel_path]
	var full := SPRITES_DIR + rel_path
	var t := ResourceLoader.load(full) as Texture2D
	_cache[rel_path] = t
	return t


static func _atlas(rel_path: String, col: int, frame_w: int, frame_h: int) -> Texture2D:
	var key := "%s#%d" % [rel_path, col]
	if _cache.has(key):
		return _cache[key]
	var sheet := _tex(rel_path)
	if sheet == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = sheet
	at.region = Rect2(col * frame_w, 0, frame_w, frame_h)
	_cache[key] = at
	return at


static func nenek_frame(state: String, frame: int = 0, word_id: String = "") -> Texture2D:
	var sheet_name := "nenek_idle"
	var count := 4
	var offset := 0
	if NENEK_SHEET_FRAMES.has(state):
		var spec: Array = NENEK_SHEET_FRAMES[state]
		sheet_name = str(spec[0])
		count = int(spec[1])
		offset = int(spec[2])
	elif state == "act":
		sheet_name = str(WORD_ACT_MAP.get(word_id, "nenek_act_maharu"))
		count = 4
	elif state.begins_with("act_"):
		sheet_name = "nenek_" + state
		count = 4
	elif state.begins_with("nenek_"):
		sheet_name = state
		count = 2 if state == "nenek_listen" else 4
	var col := offset + (frame % count)
	return _atlas("nenek/%s.png" % sheet_name, col, 128, 160)


static func icon_for_word(word_id: String, highlighted: bool = false) -> Texture2D:
	var base := str(WORD_ICON_FALLBACK.get(word_id, "icon_pelataran"))
	var suffix := "_hl" if highlighted else ""
	return _tex("icons/%s%s.png" % [base, suffix])


static func person_sprite(kind: String, frame: int = 0) -> Texture2D:
	var sheet := "player_idle"
	var count := 2
	match kind:
		"player":
			sheet = "player_walk"
			count = 4
		"player_idle":
			sheet = "player_idle"
			count = 2
		"player_write":
			sheet = "player_write"
			count = 2
		"kid":
			sheet = "kid_climb"
			count = 2
		"kid_wave":
			sheet = "kid_wave"
			count = 2
		"mother":
			sheet = "mother_idle"
			count = 2
		"mother_shout":
			sheet = "mother_shout"
			count = 4
	return _atlas("side_characters/%s.png" % sheet, frame % count, 28, 48)


static func bg_sky(phase: String) -> Texture2D:
	return _tex("backgrounds/bg_sky_%s.png" % phase)


static func bg_teras_base() -> Texture2D:
	return _tex("backgrounds/bg_teras_base.png")


static func bg_lights_overlay() -> Texture2D:
	return _tex("backgrounds/bg_lights_overlay.png")


static func menu_bg() -> Texture2D:
	return _tex("backgrounds/menu_bg.png")


static func ending_bg(is_win: bool) -> Texture2D:
	return _tex("backgrounds/%s.png" % ("end_win" if is_win else "end_lose"))


static func approach_bg() -> Texture2D:
	return _tex("backgrounds/approach_bg.png")


static func tree_sprite() -> Texture2D:
	return _tex("props/tree.png")


static func house_far() -> Texture2D:
	return _tex("props/house_nenek.png")


static func house_neighbor() -> Texture2D:
	return _tex("props/house_neighbor.png")


static func fence_post() -> Texture2D:
	return _tex("props/fence_post.png")


static func bush_sprite() -> Texture2D:
	return _tex("props/bush.png")


static func ui_texture(tex_name: String) -> Texture2D:
	return _tex("ui/%s.png" % tex_name)
