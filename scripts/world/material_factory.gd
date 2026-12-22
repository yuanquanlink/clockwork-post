class_name CPMaterialFactory
extends RefCounted

# Procedural PBR Texture, Shader, and Storybook Typography factory.
# Warm tactile toy-town palette: matte velvet asphalt with frost edges, lacquered walnut,
# brushed brass, cozy felt snow, silky aurora curtains, and crisp Source Han / Noto CJK fonts.

static var _cache: Dictionary = {}
static var _title_font: Font
static var _ui_font: Font

static func clear_cache() -> void:
	_cache.clear()
	_title_font = null
	_ui_font = null

static func title_font() -> Font:
	if _title_font != null:
		return _title_font
	for p in [
		"C:/Windows/Fonts/Source Han Serif SC Heavy (TrueType).ttf",
		"C:/Windows/Fonts/STZHONGS.TTF",
		"C:/Windows/Fonts/Noto Serif SC Bold.otf",
		"C:/Windows/Fonts/msyhbd.ttc",
	]:
		if FileAccess.file_exists(p):
			var ff := FontFile.new()
			if ff.load_dynamic_font(p) == OK:
				_title_font = ff
				return _title_font
	return ThemeDB.fallback_font

static func ui_font() -> Font:
	if _ui_font != null:
		return _ui_font
	for p in [
		"C:/Windows/Fonts/Noto Sans SC Bold (TrueType).otf",
		"C:/Windows/Fonts/Noto Sans SC Medium (TrueType).otf",
		"C:/Windows/Fonts/msyhbd.ttc",
		"C:/Windows/Fonts/msyh.ttc",
	]:
		if FileAccess.file_exists(p):
			var ff := FontFile.new()
			if ff.load_dynamic_font(p) == OK:
				_ui_font = ff
				return _ui_font
	return ThemeDB.fallback_font

static func _hash_noise(x: int, y: int, seed_v: int) -> float:
	var n := (x * 374761393 + y * 668265263 + seed_v * 1442695041) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177
	n = (n ^ (n >> 16)) & 0x7fffffff
	return float(n % 10000) / 10000.0

static func walnut_material(dark: bool = false) -> StandardMaterial3D:
	var key := "walnut_dark" if dark else "walnut"
	if _cache.has(key):
		return _cache[key]
	var w := 256; var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var base := Color("4e2e1a") if dark else Color("7d4c2a")
	var grain := Color("301a0d") if dark else Color("543018")
	for y in h:
		for x in w:
			var wave := sin(float(y) * 0.16 + sin(float(x) * 0.045) * 2.8) * 0.5 + 0.5
			var fine := _hash_noise(x, y / 2, 11) * 0.18
			var plank := 0.86 if (y % 64) < 3 else 1.0
			img.set_pixel(x, y, base.lerp(grain, wave * 0.48 + fine) * plank)
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.40 if not dark else 0.48
	m.metallic = 0.06
	m.clearcoat_enabled = true
	m.clearcoat = 0.34
	m.clearcoat_roughness = 0.30
	m.uv1_scale = Vector3(3.0, 2.0, 3.0)
	_cache[key] = m
	return m

static func brass_material() -> StandardMaterial3D:
	if _cache.has("brass"):
		return _cache["brass"]
	var w := 128; var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var b1 := Color("f2ca6b")
	var b2 := Color("c49032")
	for y in h:
		var streak := _hash_noise(0, y, 73) * 0.28
		for x in w:
			var fine := _hash_noise(x, y, 91) * 0.08
			img.set_pixel(x, y, b1.lerp(b2, clampf(streak + fine, 0.0, 1.0)))
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.metallic = 0.86
	m.roughness = 0.22
	m.clearcoat_enabled = true
	m.clearcoat = 0.28
	_cache["brass"] = m
	return m

static func felt_snow_material() -> StandardMaterial3D:
	if _cache.has("snow"):
		return _cache["snow"]
	var w := 256; var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var s1 := Color("d6e3f0")
	var s2 := Color("b4cae0")
	for y in h:
		for x in w:
			var weave := (sin(float(x) * 0.38) * sin(float(y) * 0.38)) * 0.06
			var speckle := 0.25 if _hash_noise(x, y, 307) > 0.989 else 0.0
			var fuzz := _hash_noise(x, y, 17) * 0.18
			img.set_pixel(x, y, s1.lerp(s2, clampf(fuzz + weave, 0.0, 1.0)) + Color(speckle, speckle, speckle * 1.1, 0.0))
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.90
	m.metallic = 0.0
	m.rim_enabled = true
	m.rim = 0.30
	m.rim_tint = 0.45
	m.uv1_scale = Vector3(16.0, 16.0, 16.0)
	_cache["snow"] = m
	return m

static func road_material() -> StandardMaterial3D:
	if _cache.has("road"):
		return _cache["road"]
	var w := 256; var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	# Soft cozy matte storybook slate road (zero harsh tile grid lines!) with cream edge stripes & snow dusting
	var r_mid := Color("4f647d")
	var r_side := Color("41546b")
	var frost := Color("c6dcf0")
	var stripe := Color("f7ecd4")
	for y in h:
		for x in w:
			var u := float(x) / float(w)
			var edge_d := absf(u - 0.5) * 2.0 # 0 at center, 1 at edge
			var n := _hash_noise(x, y, 501)
			var soft_grain := (_hash_noise(x / 2, y / 2, 131) - 0.5) * 0.08
			var c := r_mid.lerp(r_side, edge_d * 0.65) + Color(soft_grain, soft_grain, soft_grain * 1.15, 0.0)
			# Subtle tire-track polish along +/- 0.38 lanes for racing line readability!
			var lane_d := absf(edge_d - 0.42)
			if lane_d < 0.14:
				c = c.lightened(0.05 * (1.0 - lane_d / 0.14))
			# Painted warm cream edge shoulder line
			if edge_d > 0.875 and edge_d < 0.915:
				c = stripe
			# Gentle feathered snow dusting hugging outer edge
			elif edge_d >= 0.915:
				var ft := clampf((edge_d - 0.915) / 0.085, 0.0, 1.0)
				c = c.lerp(frost, ft * (0.48 + 0.48 * n))
			elif edge_d > 0.78 and n > 0.72:
				c = c.lerp(frost, (edge_d - 0.78) * 1.4)
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.72
	m.metallic = 0.04
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_scale = Vector3(1.0, 1.0, 1.0)
	_cache["road"] = m
	return m

static func pine_material(dark: bool = false) -> StandardMaterial3D:
	var key := "pine_dark" if dark else "pine"
	if _cache.has(key):
		return _cache[key]
	var w := 128; var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var p1 := Color("165a4f") if dark else Color("237e6c")
	var p2 := Color("0f403b") if dark else Color("175f52")
	for y in h:
		for x in w:
			var n := _hash_noise(x, y, 223)
			var needle := sin(float(x) * 0.65 + float(y) * 0.35) * 0.5 + 0.5
			img.set_pixel(x, y, p1.lerp(p2, clampf(n * 0.45 + needle * 0.3, 0.0, 1.0)))
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.78
	m.metallic = 0.02
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.28
	_cache[key] = m
	return m

static func aurora_shader_material() -> ShaderMaterial:
	if _cache.has("aurora"):
		return _cache["aurora"]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform float time_scale = 0.36;
void fragment() {
	float sway = sin(UV.x * 6.5 + TIME * time_scale) * 0.5 + 0.5;
	float ray = pow(sin(UV.x * 24.0 - TIME * time_scale * 0.85 + UV.y * 2.2) * 0.5 + 0.5, 1.5);
	float vfade = smoothstep(0.0, 0.26, UV.y) * smoothstep(1.0, 0.14, UV.y);
	float hfade = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	vec3 c1 = vec3(0.24, 0.98, 0.82);
	vec3 c2 = vec3(0.46, 0.68, 1.00);
	vec3 c3 = vec3(0.98, 0.62, 0.88);
	vec3 col = mix(c1, mix(c2, c3, ray * 0.58), sway);
	float strength = vfade * hfade * (0.36 + 0.64 * ray * (0.45 + 0.55 * sway));
	ALBEDO = col * 1.35;
	ALPHA = strength * 0.78;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_cache["aurora"] = m
	return m

static func left_scrim_texture() -> GradientTexture2D:
	if _cache.has("left_scrim"):
		return _cache["left_scrim"]
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.03, 0.08, 0.18, 0.84),
		Color(0.03, 0.08, 0.18, 0.56),
		Color(0.03, 0.08, 0.18, 0.0),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 512
	tex.height = 8
	tex.fill_from = Vector2(0.0, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	_cache["left_scrim"] = tex
	return tex

static func panel_style(bg: Color, border: Color, radius: int = 12, bw: int = 2, pad: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = int(pad * 0.72)
	sb.content_margin_bottom = int(pad * 0.72)
	sb.shadow_color = Color(0.01, 0.03, 0.08, 0.36)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	return sb

static func button_style(bg: Color, border: Color, radius: int = 10, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0.02, 0.04, 0.1, 0.32)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb

static func input_style(bg: Color, border: Color, radius: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb
