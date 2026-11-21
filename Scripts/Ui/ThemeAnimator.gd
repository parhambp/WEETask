extends Control

var _time := 0.0
var _sprites: Array = []
var _glows: Array = []
var _twinkles: Array = []
var _placed: Array = []
var _scenes: Array = []
var _window_nodes: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(_place_all)

func build(list: Array) -> void:
	for c in get_children():
		c.queue_free()
	_sprites.clear()
	_glows.clear()
	_twinkles.clear()
	_placed.clear()
	_scenes.clear()
	_window_nodes.clear()
	for a in list:
		match str(a.get("type", "")):
			"scene":
				_add_scene(a)
			"dim":
				_add_dim(a)
			"sprite":
				_add_sprite(a)
			"glow":
				_add_glow(a)
			"embers":
				_add_embers(a)
			"twinkle":
				_add_twinkle(a)
	_place_all()

func _add_scene(a: Dictionary) -> void:
	var texs: Array = a.get("texs", [])
	if texs.is_empty() and a.has("tex"):
		texs = [a["tex"]]
	if texs.is_empty():
		return
	var nodes: Array = []
	for k in (2 if texs.size() > 1 else 1):
		var r := TextureRect.new()
		r.texture = texs[k % texs.size()]
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		nodes.append(r)
	_scenes.append({"nodes": nodes, "texs": texs, "fps": clampf(float(a.get("fps", 5)), 0.5, 30.0)})
	_update_scenes()

func _add_dim(a: Dictionary) -> void:
	var r := ColorRect.new()
	r.color = Color(Color(str(a.get("color", "#0a0820"))), clampf(float(a.get("alpha", 0.5)), 0.0, 0.9))
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _update_scenes() -> void:
	var win := get_viewport().get_visible_rect().size
	for sc in _scenes:
		for r in sc["nodes"]:
			r.size = win
			r.global_position = Vector2.ZERO
	for w in _window_nodes:
		w["node"].global_position = win * w["anchor"] + w["offset"]

func _anchor(a: Dictionary) -> Vector2:
	var v = a.get("anchor", [0.5, 0.5])
	if v is Array and v.size() == 2:
		return Vector2(clampf(float(v[0]), 0.0, 1.0), clampf(float(v[1]), 0.0, 1.0))
	return Vector2(0.5, 0.5)

func _place_all() -> void:
	for p in _placed:
		p["node"].position = size * p["anchor"] + p["offset"]

func _add_sprite(a: Dictionary) -> void:
	var tex: Texture2D = a["tex"]
	var frames := clampi(int(a.get("frames", 1)), 1, 32)
	var fw: int = tex.get_width() / frames
	var fh: int = tex.get_height()
	var sc := clampf(float(a.get("scale", 1)), 0.1, 8.0)
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = Rect2(0, 0, fw, fh)
	var r := TextureRect.new()
	r.texture = atlas
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if sc < 1.0 else CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(fw, fh) * sc
	add_child(r)
	_placed.append({"node": r, "anchor": _anchor(a), "offset": Vector2(-r.size.x / 2.0, -r.size.y)})
	_sprites.append({"atlas": atlas, "frames": frames, "fps": clampf(float(a.get("fps", 8)), 1.0, 30.0), "fw": fw, "fh": fh})

func _add_glow(a: Dictionary) -> void:
	var radius := clampf(float(a.get("radius", 150)), 20.0, 600.0)
	var col := Color(str(a.get("color", "#ff8a2b")))
	var g := Gradient.new()
	g.set_color(0, Color(col, 0.6))
	g.set_color(1, Color(col, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 128
	gt.height = 128
	var r := TextureRect.new()
	r.texture = gt
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(radius * 2.0, radius * 2.0)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	r.material = m
	add_child(r)
	if str(a.get("space", "")) == "window":
		_window_nodes.append({"node": r, "anchor": _anchor(a), "offset": Vector2(-radius, -radius)})
	else:
		_placed.append({"node": r, "anchor": _anchor(a), "offset": Vector2(-radius, -radius)})
	_glows.append({"node": r, "flicker": clampf(float(a.get("flicker", 0.25)), 0.0, 1.0), "seed": float(a.get("seed", randf() * 10.0))})

func _add_embers(a: Dictionary) -> void:
	var col := Color(str(a.get("color", "#ffb347")))
	var g := Gradient.new()
	g.set_color(0, col)
	g.set_color(1, Color(col, 0.0))
	var p := CPUParticles2D.new()
	p.amount = clampi(int(a.get("count", 20)), 1, 60)
	p.lifetime = 2.2
	p.preprocess = 2.2
	p.direction = Vector2(0, -1)
	p.spread = 22.0
	p.gravity = Vector2(0, -8)
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 60.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 3.5
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 14.0
	p.color_ramp = g
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(p)
	_placed.append({"node": p, "anchor": _anchor(a), "offset": Vector2.ZERO})

func _add_twinkle(a: Dictionary) -> void:
	var n := clampi(int(a.get("count", 20)), 1, 60)
	var col := Color(str(a.get("color", "#ffffff")))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		var s := ColorRect.new()
		s.color = col
		s.size = Vector2(3, 3)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(s)
		_placed.append({"node": s, "anchor": Vector2(rng.randf(), rng.randf() * 0.55), "offset": Vector2.ZERO})
		_twinkles.append({"node": s, "phase": rng.randf() * TAU, "speed": rng.randf_range(0.8, 2.4)})

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_update_scenes()
	for sc in _scenes:
		var texs: Array = sc["texs"]
		if texs.size() < 2:
			continue
		var t: float = _time * float(sc["fps"])
		var i: int = int(t) % texs.size()
		var frac: float = t - floorf(t)
		sc["nodes"][0].texture = texs[i]
		sc["nodes"][1].texture = texs[(i + 1) % texs.size()]
		sc["nodes"][1].modulate.a = frac
	for s in _sprites:
		var f: int = int(_time * s["fps"]) % int(s["frames"])
		s["atlas"].region = Rect2(f * s["fw"], 0, s["fw"], s["fh"])
	for g in _glows:
		var k: float = 0.5 + 0.5 * sin(_time * 11.0 + g["seed"]) * sin(_time * 5.3 + g["seed"] * 2.0)
		g["node"].modulate.a = 1.0 - g["flicker"] * k
	for t in _twinkles:
		t["node"].modulate.a = 0.15 + 0.85 * (0.5 + 0.5 * sin(_time * t["speed"] + t["phase"]))
