extends Control

# ===== BAGIAN 1: INTI EDITOR, EXPLORER, PROPERTIES, TOOLBOX =====
var viewport_container: SubViewportContainer
var world: Node3D
var env_ref: Environment
var sun_ref: DirectionalLight3D
var camera_pivot: Node3D
var camera: Camera3D
var objects: Array = []
var selected: MeshInstance3D = null
var jumlah = {}
var yaw = 0.6
var pitch = -0.55
var jarak_kamera = 38.0
var dragging = false
var panning = false
var mode_play = false
var player: CharacterBody3D
var npc_ref: Node3D
var arah_jalan = Vector3.ZERO
var warna_list = [Color.RED, Color.BLUE, Color.GREEN, Color.YELLOW, Color.ORANGE, Color.PURPLE, Color.CYAN, Color(1, 0.4, 0.7), Color.WHITE, Color.BLACK, Color(0.6, 0.3, 0.1), Color(0.5, 0.5, 0.5)]
var warna_index = 0
var material_list = ["Plastic", "Wood", "Metal", "Glass", "Neon", "Brick", "Concrete", "Grass", "Slate", "Marble", "DiamondPlate", "Foil", "Sand", "Fabric", "Ice", "ForceField"]
var material_index = 0
var extra_items: Array = []
var settings_panel: Panel
var settings_box: VBoxContainer
var settings_label: Label
var http_request: HTTPRequest
var allow_http = false
var kontrol = {}
var fitur_panel: Panel
var script_panel: Panel
var script_box: TextEdit
var script_output: Label
var animasi_putar = false
var animasi_mantul = false
var npc_ikut = false
var waktu_animasi = 0.0
var explorer_box: VBoxContainer
var prop_name: LineEdit
var prop_pos: Array = []
var prop_size: Array = []
var prop_rot: Array = []
var prop_transparency: SpinBox
var prop_anchored: CheckBox
var prop_cancollide: CheckBox
var prop_can_touch: CheckBox
var prop_can_query: CheckBox
var prop_cast_shadow: CheckBox
var undo_stack: Array = []
var redo_stack: Array = []
var clipboard_objek = null
var grid_snap = 1.0
var rotate_snap = 15.0
var coins = 0
var level = 1
var tool_aktif = "Select"
var terrain_tinggi = {}
var gui_items: Array = []
var keyframes: Array = []
var touch_awal = Vector2.ZERO
var touch_bergerak = false

func _ready():
	$Kembali.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Home.tscn"))
	$Play.pressed.connect(mulai_play)
	$Stop.pressed.connect(stop_play)
	$Save.pressed.connect(simpan)
	$TambahPart.pressed.connect(func(): tambah_objek("Part"))
	$TambahBola.pressed.connect(func(): tambah_objek("Bola"))
	$TambahSpawn.pressed.connect(func(): tambah_objek("Spawn"))
	buat_viewport_3d()
	buat_explorer_asli()
	buat_properties_asli()
	buat_toolbox_tambahan()
	buat_settings()
	buat_fitur_besar()
	buat_tombol_editor()
	buat_tombol_play()
	muat_simpanan()
	update_explorer()
	$ViewportLabel.text = ""

func _process(delta):
	waktu_animasi += delta
	if animasi_putar and selected:
		selected.rotation.y += delta * 2.0
	if animasi_mantul and selected:
		selected.position.y += sin(waktu_animasi * 4.0) * delta * 2.0
	if npc_ikut and npc_ref and player:
		var tujuan = player.global_position + Vector3(2, 0, 2)
		npc_ref.global_position = npc_ref.global_position.lerp(tujuan, delta * 2.0)

func buat_viewport_3d():
	viewport_container = SubViewportContainer.new()
	viewport_container.position = Vector2(220, 70)
	viewport_container.size = Vector2(840, 650)
	viewport_container.stretch = true
	add_child(viewport_container)
	move_child(viewport_container, 2)
	var sub = SubViewport.new()
	sub.size = Vector2i(840, 650)
	sub.own_world_3d = true
	sub.physics_object_picking = true
	viewport_container.add_child(sub)
	world = Node3D.new()
	sub.add_child(world)
	var env = WorldEnvironment.new()
	env_ref = Environment.new()
	env_ref.background_mode = Environment.BG_COLOR
	env_ref.background_color = Color(0.53, 0.75, 0.92)
	env_ref.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_ref.ambient_light_color = Color.WHITE
	env_ref.ambient_light_energy = 0.7
	env.environment = env_ref
	world.add_child(env)
	sun_ref = DirectionalLight3D.new()
	sun_ref.rotation_degrees = Vector3(-50, -30, 0)
	sun_ref.shadow_enabled = true
	world.add_child(sun_ref)
	camera_pivot = Node3D.new()
	world.add_child(camera_pivot)
	camera = Camera3D.new()
	camera_pivot.add_child(camera)
	update_kamera()
	buat_mesh("Baseplate", "Part", Vector3(0, -0.5, 0), Vector3(64, 1, 64), Color(0.45, 0.45, 0.45), true)
	buat_mesh("SpawnLocation", "Spawn", Vector3(0, 0.25, 0), Vector3(6, 0.5, 6), Color(0.2, 0.8, 0.3), false)
	viewport_container.gui_input.connect(_on_viewport_input)

func update_kamera():
	camera_pivot.rotation = Vector3(pitch, yaw, 0)
	camera.position = Vector3(0, 0, jarak_kamera)

func _on_viewport_input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			jarak_kamera = max(5.0, jarak_kamera - 3.0)
			update_kamera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			jarak_kamera = min(120.0, jarak_kamera + 3.0)
			update_kamera()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			dragging = event.pressed
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			panning = event.pressed
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not mode_play:
			pilih_di_layar(event.position)
	elif event is InputEventMouseMotion:
		if dragging:
			yaw -= event.relative.x * 0.01
			pitch = clamp(pitch - event.relative.y * 0.01, -1.4, 1.4)
			update_kamera()
		elif panning:
			var kanan = camera.global_transform.basis.x
			var atas = camera.global_transform.basis.y
			camera_pivot.position += (-kanan * event.relative.x + atas * event.relative.y) * 0.05
	elif event is InputEventScreenTouch:
		if event.pressed:
			touch_awal = event.position
			touch_bergerak = false
		elif not touch_bergerak and not mode_play:
			pilih_di_layar(event.position)
	elif event is InputEventScreenDrag:
		if event.position.distance_to(touch_awal) > 12.0:
			touch_bergerak = true
		yaw -= event.relative.x * 0.01
		pitch = clamp(pitch - event.relative.y * 0.01, -1.4, 1.4)
		update_kamera()

func pilih_di_layar(posisi_layar):
	var asal = camera.project_ray_origin(posisi_layar)
	var arah = camera.project_ray_normal(posisi_layar)
	var query = PhysicsRayQueryParameters3D.create(asal, asal + arah * 500.0, 2)
	var hasil = world.get_world_3d().direct_space_state.intersect_ray(query)
	if hasil.has("collider"):
		var induk = hasil["collider"].get_parent()
		if induk is MeshInstance3D:
			pilih_objek(induk)

func buat_mesh(nama, tipe, pos, ukuran, warna, terkunci):
	var mi = MeshInstance3D.new()
	mi.name = nama
	mi.position = pos
	mi.scale = ukuran
	if tipe == "Bola":
		var m = SphereMesh.new()
		m.radius = 0.5
		m.height = 1.0
		mi.mesh = m
	elif tipe == "Silinder" or tipe == "Koin":
		var m = CylinderMesh.new()
		m.top_radius = 0.5
		m.bottom_radius = 0.5
		m.height = 1.0
		mi.mesh = m
	elif tipe == "Wedge":
		var m = PrismMesh.new()
		m.size = Vector3.ONE
		mi.mesh = m
	else:
		var m = BoxMesh.new()
		m.size = Vector3.ONE
		mi.mesh = m
	mi.set_meta("tipe", tipe)
	mi.set_meta("warna", warna)
	mi.set_meta("material", "Plastic")
	mi.set_meta("anchored", true)
	mi.set_meta("cancollide", true)
	mi.set_meta("cantouch", true)
	mi.set_meta("canquery", true)
	mi.set_meta("transparency", 0.0)
	mi.set_meta("terkunci", terkunci)
	var body = StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 3
	body.collision_mask = 0
	var shape = CollisionShape3D.new()
	if tipe == "Bola":
		var s = SphereShape3D.new()
		s.radius = 0.5
		shape.shape = s
	elif tipe == "Silinder" or tipe == "Koin":
		var s = CylinderShape3D.new()
		s.radius = 0.5
		s.height = 1.0
		shape.shape = s
	else:
		var s = BoxShape3D.new()
		s.size = Vector3.ONE
		shape.shape = s
	body.add_child(shape)
	mi.add_child(body)
	world.add_child(mi)
	objects.append(mi)
	terapkan_material(mi)
	return mi

func terapkan_material(mi):
	var warna: Color = mi.get_meta("warna")
	var bahan = mi.get_meta("material")
	var transparan = float(mi.get_meta("transparency"))
	var mat = StandardMaterial3D.new()
	mat.albedo_color = warna
	mat.roughness = 0.8
	if bahan == "Metal" or bahan == "Foil" or bahan == "DiamondPlate":
		mat.metallic = 0.9
		mat.roughness = 0.3
	elif bahan == "Glass" or bahan == "Ice":
		transparan = max(transparan, 0.5)
		mat.roughness = 0.1
	elif bahan == "Neon" or bahan == "ForceField":
		mat.emission_enabled = true
		mat.emission = warna
		mat.emission_energy_multiplier = 2.0
	elif bahan == "Wood" or bahan == "Brick":
		mat.roughness = 1.0
	elif bahan == "Marble":
		mat.roughness = 0.2
	if transparan > 0.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = 1.0 - transparan
	mi.material_override = mat
	var body = mi.get_node_or_null("Body")
	if body:
		body.collision_layer = (1 if mi.get_meta("cancollide") else 0) | 2

func nama_unik(dasar):
	jumlah[dasar] = int(jumlah.get(dasar, 0)) + 1
	return dasar + str(jumlah[dasar])

func tambah_objek(tipe):
	catat_undo()
	var pos = Vector3(randf_range(-6, 6), 2, randf_range(-6, 6))
	var ukuran = Vector3(4, 1, 2)
	var warna = warna_list[warna_index]
	if tipe == "Bola":
		ukuran = Vector3(3, 3, 3)
	elif tipe == "Spawn":
		ukuran = Vector3(6, 0.5, 6)
		warna = Color(0.2, 0.8, 0.3)
	elif tipe == "Silinder":
		ukuran = Vector3(3, 4, 3)
	elif tipe == "Wedge":
		ukuran = Vector3(4, 3, 4)
	var mi = buat_mesh(nama_unik(tipe), tipe, pos, ukuran, warna, false)
	mi.set_meta("material", material_list[material_index])
	terapkan_material(mi)
	pilih_objek(mi)
	update_explorer()

func spawn_kotak(nama, pos, ukuran, warna, tipe = "Part"):
	var mi = buat_mesh(nama_unik(nama), tipe, pos, ukuran, warna, false)
	return mi

func pilih_objek(mi):
	if selected and is_instance_valid(selected):
		var lama = selected.get_node_or_null("SelectionBox")
		if lama:
			lama.queue_free()
	selected = mi
	if mi:
		var kotak = MeshInstance3D.new()
		kotak.name = "SelectionBox"
		var m = BoxMesh.new()
		m.size = Vector3(1.06, 1.06, 1.06)
		kotak.mesh = m
		var mat = StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1, 0.85, 0, 0.25)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		kotak.material_override = mat
		mi.add_child(kotak)
	isi_properties()
	update_explorer()

func panel_baru(pos, ukuran, judul):
	var panel = Panel.new()
	panel.position = pos
	panel.size = ukuran
	add_child(panel)
	var label = Label.new()
	label.text = judul
	label.position = Vector2(8, 4)
	panel.add_child(label)
	var scroll = ScrollContainer.new()
	scroll.position = Vector2(4, 28)
	scroll.size = ukuran - Vector2(8, 32)
	panel.add_child(scroll)
	var box = VBoxContainer.new()
	box.custom_minimum_size.x = ukuran.x - 24
	scroll.add_child(box)
	return box

func tombol_baru(parent, teks, fungsi):
	var b = Button.new()
	b.text = teks
	b.pressed.connect(fungsi)
	parent.add_child(b)
	return b

func buat_explorer_asli():
	explorer_box = panel_baru(Vector2(1070, 70), Vector2(200, 300), "Explorer")

func update_explorer():
	if not explorer_box:
		return
	for anak in explorer_box.get_children():
		anak.queue_free()
	for obj in objects:
		if not is_instance_valid(obj):
			continue
		var teks = obj.name
		if obj == selected:
			teks = "> " + teks
		tombol_baru(explorer_box, teks, pilih_objek.bind(obj))

func spin_baru(parent, teks, minv, maxv, langkah):
	var baris = HBoxContainer.new()
	var label = Label.new()
	label.text = teks
	label.custom_minimum_size.x = 70
	baris.add_child(label)
	var spin = SpinBox.new()
	spin.min_value = minv
	spin.max_value = maxv
	spin.step = langkah
	spin.custom_minimum_size.x = 95
	baris.add_child(spin)
	parent.add_child(baris)
	return spin

func centang_baru(parent, teks):
	var c = CheckBox.new()
	c.text = teks
	parent.add_child(c)
	return c

func buat_properties_asli():
	var box = panel_baru(Vector2(1070, 380), Vector2(200, 330), "Properties")
	prop_name = LineEdit.new()
	prop_name.placeholder_text = "Name"
	box.add_child(prop_name)
	for i in 3:
		prop_pos.append(spin_baru(box, "Pos " + "XYZ"[i], -500, 500, 0.5))
	for i in 3:
		prop_size.append(spin_baru(box, "Size " + "XYZ"[i], 0.1, 200, 0.5))
	for i in 3:
		prop_rot.append(spin_baru(box, "Rot " + "XYZ"[i], -360, 360, 5))
	prop_transparency = spin_baru(box, "Transp", 0, 1, 0.1)
	prop_anchored = centang_baru(box, "Anchored")
	prop_cancollide = centang_baru(box, "CanCollide")
	prop_can_touch = centang_baru(box, "CanTouch")
	prop_can_query = centang_baru(box, "CanQuery")
	prop_cast_shadow = centang_baru(box, "CastShadow")
	tombol_baru(box, "Terapkan", terapkan_properties)
	tombol_baru(box, "Duplicate", duplikat_objek)
	tombol_baru(box, "Delete", hapus_objek)

func isi_properties():
	if not selected or not prop_name:
		return
	prop_name.text = selected.name
	for i in 3:
		prop_pos[i].value = selected.position[i]
		prop_size[i].value = selected.scale[i]
		prop_rot[i].value = selected.rotation_degrees[i]
	prop_transparency.value = float(selected.get_meta("transparency"))
	prop_anchored.button_pressed = selected.get_meta("anchored")
	prop_cancollide.button_pressed = selected.get_meta("cancollide")
	prop_can_touch.button_pressed = selected.get_meta("cantouch")
	prop_can_query.button_pressed = selected.get_meta("canquery")
	prop_cast_shadow.button_pressed = selected.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func terapkan_properties():
	if not selected:
		return
	catat_undo()
	if prop_name.text.strip_edges() != "":
		selected.name = prop_name.text.strip_edges()
	selected.position = Vector3(prop_pos[0].value, prop_pos[1].value, prop_pos[2].value)
	selected.scale = Vector3(prop_size[0].value, prop_size[1].value, prop_size[2].value)
	selected.rotation_degrees = Vector3(prop_rot[0].value, prop_rot[1].value, prop_rot[2].value)
	selected.set_meta("transparency", prop_transparency.value)
	selected.set_meta("anchored", prop_anchored.button_pressed)
	selected.set_meta("cancollide", prop_cancollide.button_pressed)
	selected.set_meta("cantouch", prop_can_touch.button_pressed)
	selected.set_meta("canquery", prop_can_query.button_pressed)
	selected.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if prop_cast_shadow.button_pressed else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terapkan_material(selected)
	update_explorer()

func duplikat_objek():
	if not selected:
		return
	catat_undo()
	var mi = buat_mesh(nama_unik(selected.name), selected.get_meta("tipe"), selected.position + Vector3(3, 0, 3), selected.scale, selected.get_meta("warna"), false)
	mi.rotation = selected.rotation
	mi.set_meta("material", selected.get_meta("material"))
	mi.set_meta("transparency", selected.get_meta("transparency"))
	terapkan_material(mi)
	pilih_objek(mi)

func hapus_objek():
	if not selected or selected.get_meta("terkunci"):
		return
	catat_undo()
	objects.erase(selected)
	selected.queue_free()
	selected = null
	update_explorer()

func buat_toolbox_tambahan():
	var box = panel_baru(Vector2(10, 430), Vector2(200, 280), "Toolbox")
	var daftar = ["Rumah", "Mobil", "Pohon", "Menara", "Jembatan", "Tangga", "Koin", "Checkpoint", "Portal", "Api", "Air", "Gunung", "Dinding", "Lantai", "Atap", "Pintu", "Jendela", "Lampu", "Dummy", "Robot", "Silinder", "Wedge", "BolaBesar", "TembokBata"]
	for nama in daftar:
		tombol_baru(box, nama, spawn_preset.bind(nama))

func spawn_preset(nama):
	catat_undo()
	var o = Vector3(randf_range(-12, 12), 0, randf_range(-12, 12))
	match nama:
		"Rumah":
			spawn_kotak("Lantai", o + Vector3(0, 0.5, 0), Vector3(12, 1, 10), Color(0.7, 0.6, 0.5))
			spawn_kotak("Dinding", o + Vector3(0, 4, -5), Vector3(12, 7, 1), Color(0.9, 0.85, 0.7))
			spawn_kotak("Dinding", o + Vector3(-6, 4, 0), Vector3(1, 7, 10), Color(0.9, 0.85, 0.7))
			spawn_kotak("Dinding", o + Vector3(6, 4, 0), Vector3(1, 7, 10), Color(0.9, 0.85, 0.7))
			spawn_kotak("Atap", o + Vector3(0, 9, 0), Vector3(14, 1, 12), Color(0.7, 0.2, 0.2))
			spawn_kotak("Pintu", o + Vector3(0, 3, 5), Vector3(3, 6, 0.5), Color(0.4, 0.25, 0.1))
		"Mobil":
			spawn_kotak("Bodi", o + Vector3(0, 1.5, 0), Vector3(8, 2, 4), Color.RED)
			spawn_kotak("Kabin", o + Vector3(0, 3.5, 0), Vector3(4, 2, 3.5), Color(0.2, 0.2, 0.3))
			for x in [-3, 3]:
				for z in [-2, 2]:
					var roda = spawn_kotak("Roda", o + Vector3(x, 1, z), Vector3(2, 2, 1), Color.BLACK, "Silinder")
					roda.rotation_degrees.x = 90
		"Pohon":
			spawn_kotak("Batang", o + Vector3(0, 3, 0), Vector3(1.5, 6, 1.5), Color(0.4, 0.25, 0.1), "Silinder")
			spawn_kotak("Daun", o + Vector3(0, 8, 0), Vector3(6, 6, 6), Color(0.15, 0.6, 0.2), "Bola")
		"Menara":
			for i in 6:
				spawn_kotak("Menara", o + Vector3(0, 2 + i * 4, 0), Vector3(6 - i * 0.5, 4, 6 - i * 0.5), Color(0.6, 0.6, 0.65))
		"Jembatan":
			spawn_kotak("Jembatan", o + Vector3(0, 3, 0), Vector3(24, 1, 5), Color(0.5, 0.35, 0.2))
			spawn_kotak("Pagar", o + Vector3(0, 4.5, -2.5), Vector3(24, 2, 0.5), Color(0.4, 0.25, 0.1))
			spawn_kotak("Pagar", o + Vector3(0, 4.5, 2.5), Vector3(24, 2, 0.5), Color(0.4, 0.25, 0.1))
		"Tangga":
			for i in 8:
				spawn_kotak("AnakTangga", o + Vector3(i * 2, 0.5 + i, 0), Vector3(2, 1 + i * 2, 5), Color(0.7, 0.7, 0.7))
		"Koin":
			var koin = spawn_kotak("Koin", o + Vector3(0, 3, 0), Vector3(2, 0.4, 2), Color(1, 0.85, 0), "Koin")
			koin.rotation_degrees.x = 90
			koin.set_meta("material", "Neon")
			terapkan_material(koin)
		"Checkpoint":
			var cp = spawn_kotak("Checkpoint", o + Vector3(0, 0.5, 0), Vector3(6, 1, 6), Color.CYAN)
			cp.set_meta("material", "Neon")
			terapkan_material(cp)
		"Portal":
			for x in [-3, 3]:
				var tiang = spawn_kotak("Portal", o + Vector3(x, 5, 0), Vector3(1, 10, 1), Color.PURPLE)
				tiang.set_meta("material", "Neon")
				terapkan_material(tiang)
			var atas = spawn_kotak("Portal", o + Vector3(0, 10, 0), Vector3(7, 1, 1), Color.PURPLE)
			atas.set_meta("material", "Neon")
			terapkan_material(atas)
		"Api":
			var api = spawn_kotak("Api", o + Vector3(0, 2, 0), Vector3(3, 4, 3), Color.ORANGE, "Bola")
			api.set_meta("material", "Neon")
			terapkan_material(api)
			var lampu = OmniLight3D.new()
			lampu.light_color = Color.ORANGE
			lampu.omni_range = 12
			api.add_child(lampu)
		"Air":
			var air = spawn_kotak("Air", o + Vector3(0, 1, 0), Vector3(16, 2, 16), Color(0.1, 0.4, 1))
			air.set_meta("transparency", 0.5)
			air.set_meta("cancollide", false)
			terapkan_material(air)
		"Gunung":
			spawn_kotak("Gunung", o + Vector3(0, 8, 0), Vector3(18, 16, 18), Color(0.45, 0.45, 0.5), "Wedge")
		"Lampu":
			spawn_kotak("Tiang", o + Vector3(0, 4, 0), Vector3(0.6, 8, 0.6), Color.BLACK, "Silinder")
			var bola = spawn_kotak("Lampu", o + Vector3(0, 8.5, 0), Vector3(2, 2, 2), Color(1, 0.95, 0.6), "Bola")
			bola.set_meta("material", "Neon")
			terapkan_material(bola)
			var lampu2 = OmniLight3D.new()
			lampu2.omni_range = 15
			bola.add_child(lampu2)
		"Dummy", "Robot":
			var warna_bodi = Color.YELLOW if nama == "Dummy" else Color(0.7, 0.7, 0.75)
			spawn_kotak("Kepala", o + Vector3(0, 6, 0), Vector3(2, 2, 2), warna_bodi)
			spawn_kotak("Torso", o + Vector3(0, 4, 0), Vector3(3, 3, 1.5), Color.BLUE if nama == "Dummy" else Color.RED)
			spawn_kotak("Kaki", o + Vector3(-1, 1.25, 0), Vector3(1.2, 2.5, 1.2), Color.GREEN if nama == "Dummy" else Color.BLACK)
			spawn_kotak("Kaki", o + Vector3(1, 1.25, 0), Vector3(1.2, 2.5, 1.2), Color.GREEN if nama == "Dummy" else Color.BLACK)
			spawn_kotak("Tangan", o + Vector3(-2.2, 4, 0), Vector3(1, 3, 1), warna_bodi)
			spawn_kotak("Tangan", o + Vector3(2.2, 4, 0), Vector3(1, 3, 1), warna_bodi)
		"Silinder":
			tambah_objek("Silinder")
		"Wedge":
			tambah_objek("Wedge")
		"BolaBesar":
			spawn_kotak("BolaBesar", o + Vector3(0, 5, 0), Vector3(10, 10, 10), warna_list[warna_index], "Bola")
		"TembokBata":
			var bata = spawn_kotak("TembokBata", o + Vector3(0, 4, 0), Vector3(16, 8, 1), Color(0.65, 0.25, 0.2))
			bata.set_meta("material", "Brick")
			terapkan_material(bata)
		_:
			spawn_kotak(nama, o + Vector3(0, 3, 0), Vector3(8, 6, 1), warna_list[warna_index])
	update_explorer()

# ===== AKHIR BAGIAN 1, LANJUT BAGIAN 2 DI BAWAH SINI =====
# ===== BAGIAN 2: TOOLS, SETTINGS, LIGHTING, TERRAIN =====
var terrain_panel: Panel
var editor_label: Label

func snapshot():
	var data = []
	for obj in objects:
		if is_instance_valid(obj):
			data.append({"nama": obj.name, "tipe": obj.get_meta("tipe"), "pos": obj.position, "ukuran": obj.scale, "rot": obj.rotation_degrees, "warna": obj.get_meta("warna"), "material": obj.get_meta("material"), "transp": obj.get_meta("transparency"), "anchored": obj.get_meta("anchored"), "collide": obj.get_meta("cancollide"), "terkunci": obj.get_meta("terkunci")})
	return data

func pulihkan(data):
	for obj in objects:
		if is_instance_valid(obj):
			obj.queue_free()
	objects.clear()
	selected = null
	for d in data:
		var mi = buat_mesh(d["nama"], d["tipe"], d["pos"], d["ukuran"], d["warna"], d["terkunci"])
		mi.rotation_degrees = d["rot"]
		mi.set_meta("material", d["material"])
		mi.set_meta("transparency", d["transp"])
		mi.set_meta("anchored", d["anchored"])
		mi.set_meta("cancollide", d["collide"])
		terapkan_material(mi)
	update_explorer()

func catat_undo():
	undo_stack.append(snapshot())
	if undo_stack.size() > 50:
		undo_stack.pop_front()
	redo_stack.clear()

func undo():
	if undo_stack.is_empty():
		return
	redo_stack.append(snapshot())
	pulihkan(undo_stack.pop_back())

func redo():
	if redo_stack.is_empty():
		return
	undo_stack.append(snapshot())
	pulihkan(redo_stack.pop_back())

func copy_objek():
	if selected:
		clipboard_objek = {"nama": selected.name, "tipe": selected.get_meta("tipe"), "pos": selected.position, "ukuran": selected.scale, "rot": selected.rotation_degrees, "warna": selected.get_meta("warna"), "material": selected.get_meta("material"), "transp": selected.get_meta("transparency")}

func paste_objek():
	if clipboard_objek == null:
		return
	catat_undo()
	var d = clipboard_objek
	var mi = buat_mesh(nama_unik(d["nama"]), d["tipe"], d["pos"] + Vector3(3, 0, 3), d["ukuran"], d["warna"], false)
	mi.rotation_degrees = d["rot"]
	mi.set_meta("material", d["material"])
	mi.set_meta("transparency", d["transp"])
	terapkan_material(mi)
	pilih_objek(mi)

func cut_objek():
	copy_objek()
	hapus_objek()

func ganti_warna():
	warna_index = (warna_index + 1) % warna_list.size()
	if selected:
		catat_undo()
		selected.set_meta("warna", warna_list[warna_index])
		terapkan_material(selected)
	beri_tahu("Warna: " + str(warna_index + 1))

func ganti_material():
	material_index = (material_index + 1) % material_list.size()
	if selected:
		catat_undo()
		selected.set_meta("material", material_list[material_index])
		terapkan_material(selected)
	beri_tahu("Material: " + material_list[material_index])

func beri_tahu(teks):
	$ViewportLabel.text = teks
	if editor_label:
		editor_label.text = teks

func set_tool(nama):
	tool_aktif = nama
	beri_tahu("Tool: " + nama)

func gerak_objek(sumbu, arah):
	if not selected:
		return
	catat_undo()
	if tool_aktif == "Rotate":
		selected.rotation_degrees[sumbu] += rotate_snap * arah
	elif tool_aktif == "Scale":
		selected.scale[sumbu] = max(0.1, selected.scale[sumbu] + 0.5 * arah)
	else:
		selected.position[sumbu] += grid_snap * arah
	isi_properties()

func snap_posisi():
	if selected:
		catat_undo()
		selected.position = Vector3(snapped(selected.position.x, grid_snap), snapped(selected.position.y, grid_snap), snapped(selected.position.z, grid_snap))
		isi_properties()

func ke_tanah():
	if selected:
		catat_undo()
		selected.position.y = selected.scale.y / 2.0
		isi_properties()

func ke_tengah():
	if selected:
		catat_undo()
		selected.position.x = 0
		selected.position.z = 0
		isi_properties()

func cermin(sumbu):
	if selected:
		catat_undo()
		selected.position[sumbu] = -selected.position[sumbu]
		isi_properties()

func acak_warna():
	if selected:
		catat_undo()
		selected.set_meta("warna", Color(randf(), randf(), randf()))
		terapkan_material(selected)

func toggle_meta(kunci):
	if selected:
		catat_undo()
		selected.set_meta(kunci, not selected.get_meta(kunci))
		terapkan_material(selected)
		isi_properties()
		beri_tahu(kunci + ": " + str(selected.get_meta(kunci)))

func toggle_tembus():
	if selected:
		catat_undo()
		var sekarang = float(selected.get_meta("transparency"))
		selected.set_meta("transparency", 0.0 if sekarang > 0.9 else 1.0)
		terapkan_material(selected)
		isi_properties()

func salin_ke(pos):
	var mi = buat_mesh(nama_unik(selected.name), selected.get_meta("tipe"), pos, selected.scale, selected.get_meta("warna"), false)
	mi.rotation = selected.rotation
	mi.set_meta("material", selected.get_meta("material"))
	terapkan_material(mi)
	return mi

func array_lurus():
	if not selected:
		return
	catat_undo()
	for i in range(1, 6):
		salin_ke(selected.position + Vector3(i * (selected.scale.x + 1), 0, 0))
	update_explorer()

func array_lingkaran():
	if not selected:
		return
	catat_undo()
	for i in range(1, 8):
		var sudut = TAU * i / 8.0
		salin_ke(selected.position + Vector3(cos(sudut) * 10, 0, sin(sudut) * 10))
	update_explorer()

func array_grid():
	if not selected:
		return
	catat_undo()
	for x in 3:
		for z in 3:
			if x == 0 and z == 0:
				continue
			salin_ke(selected.position + Vector3(x * (selected.scale.x + 1), 0, z * (selected.scale.z + 1)))
	update_explorer()

func hapus_semua():
	catat_undo()
	var simpan = []
	for obj in objects:
		if obj.get_meta("terkunci") or obj.name == "SpawnLocation":
			simpan.append(obj)
		else:
			obj.queue_free()
	objects = simpan
	selected = null
	update_explorer()

func buat_tombol_editor():
	var panel = Panel.new()
	panel.position = Vector2(220, 8)
	panel.size = Vector2(840, 56)
	add_child(panel)
	var scroll = ScrollContainer.new()
	scroll.position = Vector2(4, 4)
	scroll.size = Vector2(832, 48)
	panel.add_child(scroll)
	var box = HBoxContainer.new()
	scroll.add_child(box)
	var daftar = [["Select", func(): set_tool("Select")], ["Move", func(): set_tool("Move")], ["Rotate", func(): set_tool("Rotate")], ["Scale", func(): set_tool("Scale")], ["Undo", undo], ["Redo", redo], ["Copy", copy_objek], ["Paste", paste_objek], ["Cut", cut_objek], ["Warna", ganti_warna], ["Material", ganti_material], ["Snap", snap_posisi], ["KeTanah", ke_tanah], ["KeTengah", ke_tengah], ["CerminX", func(): cermin(0)], ["CerminZ", func(): cermin(2)], ["AcakWarna", acak_warna], ["Anchored", func(): toggle_meta("anchored")], ["Collide", func(): toggle_meta("cancollide")], ["Kunci", func(): toggle_meta("terkunci")], ["Tembus", toggle_tembus], ["ArrayLurus", array_lurus], ["ArrayLingkaran", array_lingkaran], ["ArrayGrid", array_grid], ["HapusSemua", hapus_semua], ["Settings", toggle_settings], ["Terrain", toggle_terrain], ["Script", toggle_script], ["Fitur", toggle_fitur]]
	for item in daftar:
		tombol_baru(box, item[0], item[1])
	for sumbu in 3:
		tombol_baru(box, "XYZ"[sumbu] + "+", gerak_objek.bind(sumbu, 1))
		tombol_baru(box, "XYZ"[sumbu] + "-", gerak_objek.bind(sumbu, -1))
	editor_label = Label.new()
	editor_label.position = Vector2(230, 720 - 28)
	add_child(editor_label)

func slider_baru(parent, teks, minv, maxv, nilai, fungsi):
	var baris = HBoxContainer.new()
	var label = Label.new()
	label.text = teks
	label.custom_minimum_size.x = 150
	baris.add_child(label)
	var slider = HSlider.new()
	slider.min_value = minv
	slider.max_value = maxv
	slider.value = nilai
	slider.step = 0.01
	slider.custom_minimum_size.x = 170
	slider.value_changed.connect(fungsi)
	baris.add_child(slider)
	parent.add_child(baris)
	return slider

func centang_settings(parent, teks, nilai, fungsi):
	var c = CheckBox.new()
	c.text = teks
	c.button_pressed = nilai
	c.toggled.connect(fungsi)
	parent.add_child(c)
	return c

func atur_langit(warna, nama):
	env_ref.background_color = warna
	beri_tahu("Sky: " + nama)

func buat_settings():
	settings_box = panel_baru(Vector2(440, 90), Vector2(400, 560), "Settings / Lighting")
	settings_panel = settings_box.get_parent().get_parent()
	settings_panel.visible = false
	settings_label = Label.new()
	settings_label.text = "Atur dunia kamu"
	settings_box.add_child(settings_label)
	slider_baru(settings_box, "Sun Brightness", 0, 3, 1, func(v): sun_ref.light_energy = v)
	slider_baru(settings_box, "Ambient", 0, 2, 0.7, func(v): env_ref.ambient_light_energy = v)
	slider_baru(settings_box, "Clock Time", 0, 24, 12, func(v): sun_ref.rotation_degrees.x = -180.0 + v * 7.5)
	slider_baru(settings_box, "Sun Angle", -180, 180, -30, func(v): sun_ref.rotation_degrees.y = v)
	slider_baru(settings_box, "Fog Density", 0, 0.05, 0.01, func(v): env_ref.fog_density = v)
	slider_baru(settings_box, "Saturation", 0, 2, 1, func(v): env_ref.adjustment_enabled = true; env_ref.adjustment_saturation = v)
	slider_baru(settings_box, "Contrast", 0, 2, 1, func(v): env_ref.adjustment_enabled = true; env_ref.adjustment_contrast = v)
	slider_baru(settings_box, "Brightness Adj", 0, 2, 1, func(v): env_ref.adjustment_enabled = true; env_ref.adjustment_brightness = v)
	slider_baru(settings_box, "Camera FOV", 40, 110, 75, func(v): camera.fov = v)
	slider_baru(settings_box, "Gravity", 0, 60, 30, func(v): kontrol["gravity"] = v)
	slider_baru(settings_box, "Walk Speed", 4, 60, 16, func(v): kontrol["walkspeed"] = v)
	slider_baru(settings_box, "Jump Power", 5, 80, 28, func(v): kontrol["jumppower"] = v)
	slider_baru(settings_box, "Grid Snap", 0.25, 5, 1, func(v): grid_snap = v)
	slider_baru(settings_box, "Rotate Snap", 1, 90, 15, func(v): rotate_snap = v)
	slider_baru(settings_box, "Baseplate Size", 32, 256, 64, func(v):
		for obj in objects:
			if obj.name == "Baseplate":
				obj.scale.x = v
				obj.scale.z = v)
	centang_settings(settings_box, "Shadows", true, func(on): sun_ref.shadow_enabled = on)
	centang_settings(settings_box, "Fog", false, func(on): env_ref.fog_enabled = on)
	centang_settings(settings_box, "Bloom / Glow", false, func(on): env_ref.glow_enabled = on)
	centang_settings(settings_box, "Allow HTTP", false, func(on): allow_http = on)
	centang_settings(settings_box, "Anchored Default", true, func(on): kontrol["anchored_default"] = on)
	tombol_baru(settings_box, "Sky Siang", func(): atur_langit(Color(0.53, 0.75, 0.92), "Siang"))
	tombol_baru(settings_box, "Sky Sunset", func(): atur_langit(Color(0.98, 0.55, 0.3), "Sunset"))
	tombol_baru(settings_box, "Sky Malam", func(): atur_langit(Color(0.03, 0.05, 0.15), "Malam"))
	tombol_baru(settings_box, "Sky Mendung", func(): atur_langit(Color(0.55, 0.58, 0.62), "Mendung"))
	tombol_baru(settings_box, "Sky Ungu", func(): atur_langit(Color(0.45, 0.25, 0.7), "Ungu"))
	tombol_baru(settings_box, "Sky Pink", func(): atur_langit(Color(1, 0.65, 0.8), "Pink"))
	tombol_baru(settings_box, "Baseplate Hijau", func(): ganti_baseplate(Color(0.25, 0.65, 0.25)))
	tombol_baru(settings_box, "Baseplate Pasir", func(): ganti_baseplate(Color(0.85, 0.75, 0.5)))
	tombol_baru(settings_box, "Baseplate Abu", func(): ganti_baseplate(Color(0.45, 0.45, 0.45)))
	tombol_baru(settings_box, "Baseplate Salju", func(): ganti_baseplate(Color(0.95, 0.97, 1)))
	tombol_baru(settings_box, "Tutup Settings", toggle_settings)

func ganti_baseplate(warna):
	for obj in objects:
		if obj.name == "Baseplate":
			obj.set_meta("warna", warna)
			terapkan_material(obj)

func toggle_settings():
	settings_panel.visible = not settings_panel.visible
	if terrain_panel:
		terrain_panel.visible = false

func toggle_terrain():
	terrain_panel.visible = not terrain_panel.visible
	if settings_panel:
		settings_panel.visible = false

func buat_terrain_panel():
	pass

func cari_terrain(kunci):
	for obj in objects:
		if is_instance_valid(obj) and obj.has_meta("terrain_key") and obj.get_meta("terrain_key") == kunci:
			return obj
	return null

func terrain_satu(gx, gz, mode, warna):
	var kunci = str(gx) + "," + str(gz)
	var blok = cari_terrain(kunci)
	var tinggi = int(terrain_tinggi.get(kunci, 0))
	if mode == "naik":
		tinggi = min(20, tinggi + 1)
	elif mode == "turun":
		tinggi = max(0, tinggi - 1)
	elif mode == "rata":
		tinggi = 1
	elif mode == "cat":
		tinggi = max(1, tinggi)
	terrain_tinggi[kunci] = tinggi
	if tinggi <= 0:
		if blok:
			objects.erase(blok)
			blok.queue_free()
		return
	if not blok:
		blok = buat_mesh("Terrain", "Part", Vector3(gx * 4, tinggi * 2 - 2, gz * 4), Vector3(4, tinggi * 4, 4), warna, false)
		blok.set_meta("terrain_key", kunci)
	else:
		blok.scale = Vector3(4, tinggi * 4, 4)
		blok.position = Vector3(gx * 4, tinggi * 2 - 2, gz * 4)
		if mode == "cat":
			blok.set_meta("warna", warna)
	terapkan_material(blok)

func terrain_aksi(mode, warna = Color(0.3, 0.65, 0.3)):
	catat_undo()
	var pusat = camera_pivot.position
	if selected:
		pusat = selected.position
	var gx = int(round(pusat.x / 4.0))
	var gz = int(round(pusat.z / 4.0))
	var radius = int(kontrol.get("brush", 1))
	for x in range(gx - radius, gx + radius + 1):
		for z in range(gz - radius, gz + radius + 1):
			terrain_satu(x, z, mode, warna)
	update_explorer()
	beri_tahu("Terrain: " + mode)

func hapus_terrain():
	catat_undo()
	var sisa = []
	for obj in objects:
		if obj.has_meta("terrain_key"):
			obj.queue_free()
		else:
			sisa.append(obj)
	objects = sisa
	terrain_tinggi.clear()
	update_explorer()

func buat_panel_terrain():
	var box = panel_baru(Vector2(440, 90), Vector2(400, 520), "Terrain Editor")
	terrain_panel = box.get_parent().get_parent()
	terrain_panel.visible = false
	var info = Label.new()
	info.text = "Pilih objek sebagai pusat, lalu pakai tombol ini"
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(info)
	slider_baru(box, "Brush Size", 0, 5, 1, func(v): kontrol["brush"] = int(v))
	tombol_baru(box, "Raise / Naikkan", func(): terrain_aksi("naik"))
	tombol_baru(box, "Lower / Turunkan", func(): terrain_aksi("turun"))
	tombol_baru(box, "Flatten / Ratakan", func(): terrain_aksi("rata"))
	tombol_baru(box, "Paint Grass", func(): terrain_aksi("cat", Color(0.3, 0.65, 0.3)))
	tombol_baru(box, "Paint Sand", func(): terrain_aksi("cat", Color(0.85, 0.75, 0.5)))
	tombol_baru(box, "Paint Rock", func(): terrain_aksi("cat", Color(0.45, 0.45, 0.5)))
	tombol_baru(box, "Paint Snow", func(): terrain_aksi("cat", Color(0.95, 0.97, 1)))
	tombol_baru(box, "Paint Lava", func(): terrain_aksi("cat", Color(1, 0.35, 0.05)))
	tombol_baru(box, "Paint Dirt", func(): terrain_aksi("cat", Color(0.45, 0.3, 0.18)))
	tombol_baru(box, "Gunung Acak", gunung_acak)
	tombol_baru(box, "Pulau", pulau_terrain)
	tombol_baru(box, "Hapus Terrain", hapus_terrain)
	tombol_baru(box, "Tutup Terrain", toggle_terrain)

func gunung_acak():
	catat_undo()
	for i in 40:
		var gx = randi_range(-8, 8)
		var gz = randi_range(-8, 8)
		for j in randi_range(1, 4):
			terrain_satu(gx, gz, "naik", Color(0.45, 0.45, 0.5))
	update_explorer()

func pulau_terrain():
	catat_undo()
	for x in range(-6, 7):
		for z in range(-6, 7):
			if Vector2(x, z).length() < 6:
				terrain_satu(x, z, "rata", Color(0.85, 0.75, 0.5))
				terrain_satu(x, z, "naik", Color(0.85, 0.75, 0.5))
	update_explorer()

# ===== AKHIR BAGIAN 2, LANJUT BAGIAN 3 DI BAWAH SINI =====# ===== BAGIAN 3: SCRIPT EDITOR =====
var fitur_box: VBoxContainer
var script_vars = {}
var script_last = null
var event_sentuh = ""

func buat_fitur_besar():
	buat_panel_terrain()
	buat_script_panel()
	fitur_box = panel_baru(Vector2(390, 80), Vector2(500, 570), "Fitur Besar")
	fitur_panel = fitur_box.get_parent().get_parent()
	fitur_panel.visible = false
	buat_isi_fitur()

func toggle_script():
	script_panel.visible = not script_panel.visible
	settings_panel.visible = false
	terrain_panel.visible = false
	fitur_panel.visible = false

func toggle_fitur():
	fitur_panel.visible = not fitur_panel.visible
	settings_panel.visible = false
	terrain_panel.visible = false
	script_panel.visible = false

func buat_script_panel():
	var box = panel_baru(Vector2(380, 80), Vector2(520, 570), "Script Editor")
	script_panel = box.get_parent().get_parent()
	script_panel.visible = false
	script_box = TextEdit.new()
	script_box.custom_minimum_size = Vector2(480, 250)
	script_box.text = "print Halo dunia\nspawn Part 0 5 0\nwarna merah\nmaterial Neon\nputar 0 45 0"
	box.add_child(script_box)
	var baris = HBoxContainer.new()
	box.add_child(baris)
	tombol_baru(baris, "Run", run_script)
	tombol_baru(baris, "Clear", func(): script_box.text = "")
	tombol_baru(baris, "Output Clear", func(): script_output.text = "")
	tombol_baru(baris, "Tutup", toggle_script)
	script_output = Label.new()
	script_output.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	script_output.text = "Output script muncul di sini"
	box.add_child(script_output)
	var contoh = Label.new()
	contoh.text = "Contoh script, klik buat pakai:"
	box.add_child(contoh)
	tombol_baru(box, "Contoh: Menara Warna", func(): isi_contoh("ulang 8 spawn Part 0 2 0\nwarna acak\nmaterial Neon"))
	tombol_baru(box, "Contoh: Hujan Koin", func(): isi_contoh("hujan_koin 20\nprint Koin turun"))
	tombol_baru(box, "Contoh: Variabel dan If", func(): isi_contoh("set koin 10\ntambah koin 5\nif koin > 10 print Kamu kaya"))
	tombol_baru(box, "Contoh: Rumah dan Lampu", func(): isi_contoh("preset Rumah\npreset Lampu\nlangit sunset"))
	tombol_baru(box, "Contoh: Ledakan", func(): isi_contoh("spawn Bola 0 4 0\nwarna oranye\nledakan"))
	tombol_baru(box, "Contoh: Cepat dan Lompat Tinggi", func(): isi_contoh("kecepatan 32\nlompat 50\nprint Sekarang kamu cepat"))
	tombol_baru(box, "Sisipkan print", func(): sisipkan("print Halo"))
	tombol_baru(box, "Sisipkan spawn", func(): sisipkan("spawn Part 0 5 0"))
	tombol_baru(box, "Sisipkan ulang", func(): sisipkan("ulang 5 spawn Bola 0 6 0"))
	tombol_baru(box, "Sisipkan tunggu", func(): sisipkan("tunggu 1"))

func isi_contoh(teks):
	script_box.text = teks

func sisipkan(teks):
	script_box.text += "\n" + teks

func script_log(teks):
	script_output.text += "\n" + str(teks)
	beri_tahu(str(teks))

func angka(bagian, i, bawaan = 0.0):
	if i < bagian.size() and bagian[i].is_valid_float():
		return float(bagian[i])
	return bawaan

func target_script():
	if script_last and is_instance_valid(script_last):
		return script_last
	return selected

func warna_dari_nama(nama):
	var daftar = {"merah": Color.RED, "biru": Color.BLUE, "hijau": Color.GREEN, "kuning": Color.YELLOW, "oranye": Color.ORANGE, "ungu": Color.PURPLE, "cyan": Color.CYAN, "pink": Color(1, 0.4, 0.7), "putih": Color.WHITE, "hitam": Color.BLACK, "coklat": Color(0.5, 0.3, 0.15), "abu": Color(0.5, 0.5, 0.5), "emas": Color(1, 0.85, 0)}
	if nama == "acak":
		return Color(randf(), randf(), randf())
	return daftar.get(nama.to_lower(), Color.WHITE)

func run_script():
	script_output.text = "Menjalankan script..."
	catat_undo()
	for baris in script_box.text.split("\n"):
		await jalankan_baris(baris.strip_edges())
	script_log("Selesai")
	update_explorer()

func jalankan_baris(baris):
	if baris == "" or baris.begins_with("#") or baris.begins_with("--"):
		return
	for kunci in script_vars.keys():
		baris = baris.replace("$" + kunci, str(script_vars[kunci]))
	var bagian = baris.split(" ", false)
	if bagian.is_empty():
		return
	var perintah = bagian[0].to_lower()
	var sisa = " ".join(bagian.slice(1))
	match perintah:
		"print":
			script_log(sisa)
		"pesan":
			beri_tahu(sisa)
			script_log(sisa)
		"tunggu", "wait":
			await get_tree().create_timer(max(0.05, angka(bagian, 1, 1))).timeout
		"ulang", "repeat":
			var kali = int(angka(bagian, 1, 1))
			var isi = " ".join(bagian.slice(2))
			for i in kali:
				await jalankan_baris(isi)
		"if":
			if bagian.size() >= 5:
				var nilai = float(script_vars.get(bagian[1], 0))
				var pembanding = float(bagian[3])
				var benar = false
				match bagian[2]:
					">": benar = nilai > pembanding
					"<": benar = nilai < pembanding
					"==": benar = nilai == pembanding
					">=": benar = nilai >= pembanding
					"<=": benar = nilai <= pembanding
					"!=": benar = nilai != pembanding
				if benar:
					await jalankan_baris(" ".join(bagian.slice(4)))
		"set":
			if bagian.size() >= 3:
				var nilai = float(bagian[2]) if bagian[2].is_valid_float() else bagian[2]
				script_vars[bagian[1]] = nilai
				if bagian[1] == "koin":
					coins = int(nilai)
				if bagian[1] == "level":
					level = int(nilai)
				script_log(bagian[1] + " = " + str(nilai))
		"tambah":
			if bagian.size() >= 3:
				script_vars[bagian[1]] = float(script_vars.get(bagian[1], 0)) + float(bagian[2])
				if bagian[1] == "koin":
					coins = int(script_vars[bagian[1]])
				script_log(bagian[1] + " = " + str(script_vars[bagian[1]]))
		"kurang":
			if bagian.size() >= 3:
				script_vars[bagian[1]] = float(script_vars.get(bagian[1], 0)) - float(bagian[2])
				if bagian[1] == "koin":
					coins = int(script_vars[bagian[1]])
				script_log(bagian[1] + " = " + str(script_vars[bagian[1]]))
		"spawn":
			var tipe = bagian[1] if bagian.size() > 1 else "Part"
			var pos = Vector3(angka(bagian, 2), angka(bagian, 3, 3), angka(bagian, 4))
			var ukuran = Vector3(4, 1, 2)
			if tipe == "Bola":
				ukuran = Vector3(3, 3, 3)
			elif tipe == "Silinder":
				ukuran = Vector3(3, 4, 3)
			elif tipe == "Wedge":
				ukuran = Vector3(4, 3, 4)
			script_last = buat_mesh(nama_unik(tipe), tipe, pos, ukuran, warna_list[warna_index], false)
			pilih_objek(script_last)
		"preset":
			var peta = {"rumah": "Rumah", "mobil": "Mobil", "pohon": "Pohon", "menara": "Menara", "jembatan": "Jembatan", "tangga": "Tangga", "koin": "Koin", "checkpoint": "Checkpoint", "portal": "Portal", "api": "Api", "air": "Air", "gunung": "Gunung", "lampu": "Lampu", "dummy": "Dummy", "robot": "Robot"}
			var nama_preset = peta.get(bagian[1].to_lower(), bagian[1]) if bagian.size() > 1 else "Rumah"
			spawn_preset(nama_preset)
			script_last = objects.back() if not objects.is_empty() else null
		"warna":
			var t = target_script()
			if t:
				if bagian.size() >= 4:
					t.set_meta("warna", Color(angka(bagian, 1), angka(bagian, 2), angka(bagian, 3)))
				else:
					t.set_meta("warna", warna_dari_nama(bagian[1] if bagian.size() > 1 else "merah"))
				terapkan_material(t)
		"material":
			var t2 = target_script()
			if t2 and bagian.size() > 1:
				t2.set_meta("material", bagian[1])
				terapkan_material(t2)
		"gerak":
			var t3 = target_script()
			if t3:
				t3.position += Vector3(angka(bagian, 1), angka(bagian, 2), angka(bagian, 3))
		"posisi", "teleport_objek":
			var t4 = target_script()
			if t4:
				t4.position = Vector3(angka(bagian, 1), angka(bagian, 2), angka(bagian, 3))
		"putar":
			var t5 = target_script()
			if t5:
				t5.rotation_degrees += Vector3(angka(bagian, 1), angka(bagian, 2), angka(bagian, 3))
		"ukuran":
			var t6 = target_script()
			if t6:
				t6.scale = Vector3(max(0.1, angka(bagian, 1, 1)), max(0.1, angka(bagian, 2, 1)), max(0.1, angka(bagian, 3, 1)))
		"nama":
			var t7 = target_script()
			if t7 and sisa != "":
				t7.name = sisa
		"transparan":
			var t8 = target_script()
			if t8:
				t8.set_meta("transparency", clamp(angka(bagian, 1), 0, 1))
				terapkan_material(t8)
		"anchored":
			var t9 = target_script()
			if t9:
				t9.set_meta("anchored", bagian.size() > 1 and bagian[1] == "true")
		"collide":
			var t10 = target_script()
			if t10:
				t10.set_meta("cancollide", bagian.size() > 1 and bagian[1] == "true")
				terapkan_material(t10)
		"hapus":
			var t11 = target_script()
			if t11 and not t11.get_meta("terkunci"):
				objects.erase(t11)
				t11.queue_free()
				script_last = null
		"duplikat":
			if target_script():
				selected = target_script()
				duplikat_objek()
				script_last = selected
		"ledakan":
			ledakan_di(target_script().position if target_script() else Vector3(0, 3, 0))
		"cahaya":
			var t12 = target_script()
			if t12:
				var lampu = OmniLight3D.new()
				lampu.omni_range = angka(bagian, 1, 12)
				lampu.light_energy = angka(bagian, 2, 1)
				t12.add_child(lampu)
		"api":
			var t13 = target_script()
			if t13:
				t13.set_meta("warna", Color.ORANGE)
				t13.set_meta("material", "Neon")
				terapkan_material(t13)
				var lampu2 = OmniLight3D.new()
				lampu2.light_color = Color.ORANGE
				lampu2.omni_range = 12
				t13.add_child(lampu2)
		"hujan_koin":
			hujan_koin(int(angka(bagian, 1, 10)))
		"langit":
			var nama_langit = bagian[1].to_lower() if bagian.size() > 1 else "siang"
			if nama_langit == "malam":
				atur_langit(Color(0.03, 0.05, 0.15), "Malam")
			elif nama_langit == "sunset":
				atur_langit(Color(0.98, 0.55, 0.3), "Sunset")
			elif nama_langit == "mendung":
				atur_langit(Color(0.55, 0.58, 0.62), "Mendung")
			else:
				atur_langit(Color(0.53, 0.75, 0.92), "Siang")
		"kecepatan":
			kontrol["walkspeed"] = angka(bagian, 1, 16)
			script_log("WalkSpeed: " + str(kontrol["walkspeed"]))
		"lompat":
			kontrol["jumppower"] = angka(bagian, 1, 28)
			script_log("JumpPower: " + str(kontrol["jumppower"]))
		"gravitasi":
			kontrol["gravity"] = angka(bagian, 1, 30)
			script_log("Gravity: " + str(kontrol["gravity"]))
		"teleport":
			if player:
				player.global_position = Vector3(angka(bagian, 1), angka(bagian, 2, 5), angka(bagian, 3))
		"koin":
			coins += int(angka(bagian, 1, 1))
			script_vars["koin"] = coins
			script_log("Koin: " + str(coins))
		"level":
			level += int(angka(bagian, 1, 1))
			script_vars["level"] = level
			script_log("Level: " + str(level))
		"suara":
			bunyi_nada(angka(bagian, 1, 440))
		"musik":
			putar_musik()
		"animasi_putar":
			animasi_putar = not animasi_putar
		"animasi_mantul":
			animasi_mantul = not animasi_mantul
		"npc":
			buat_npc()
		"npc_ikut":
			npc_ikut = not npc_ikut
		"gui_teks":
			buat_gui_teks(sisa)
		"saat_sentuh":
			event_sentuh = sisa
			script_log("Event sentuh: " + sisa)
		"kamera_ke":
			if target_script():
				camera_pivot.position = target_script().position
		"bersihkan":
			hapus_semua()
		"terrain_naik":
			terrain_aksi("naik")
		"terrain_turun":
			terrain_aksi("turun")
		_:
			script_log("Perintah tidak dikenal: " + perintah)

func ledakan_di(pos):
	var bola = buat_mesh("Ledakan", "Bola", pos, Vector3(2, 2, 2), Color.ORANGE, false)
	bola.set_meta("material", "Neon")
	bola.set_meta("cancollide", false)
	terapkan_material(bola)
	var lampu = OmniLight3D.new()
	lampu.light_color = Color.ORANGE
	lampu.omni_range = 20
	bola.add_child(lampu)
	bunyi_nada(90)
	var tween = create_tween()
	tween.tween_property(bola, "scale", Vector3(14, 14, 14), 0.45)
	tween.tween_callback(func():
		objects.erase(bola)
		bola.queue_free()
		update_explorer())

func hujan_koin(jumlah_koin):
	for i in jumlah_koin:
		var koin = buat_mesh(nama_unik("Koin"), "Koin", Vector3(randf_range(-18, 18), randf_range(12, 22), randf_range(-18, 18)), Vector3(2, 0.4, 2), Color(1, 0.85, 0), false)
		koin.rotation_degrees.x = 90
		koin.set_meta("material", "Neon")
		terapkan_material(koin)
		var tween = create_tween()
		tween.tween_property(koin, "position:y", 1.2, randf_range(0.8, 1.6))
	update_explorer()

# ===== AKHIR BAGIAN 3, LANJUT BAGIAN 4 DI BAWAH SINI =====# ===== BAGIAN 4: PLAY MODE, PLAYER, NPC, PHYSICS, GUI =====
var play_panel: Panel
var play_label: Label
var health = 100
var respawn_pos = Vector3(0, 4, 0)
var lompat_flag = false
var lari_flag = false
var terbang_flag = false
var kecepatan_objek = {}
var npc_target = Vector3.ZERO
var npc_timer = 0.0
var sentuh_timer = 0.0
var portal_timer = 0.0
var boost_timer = 0.0

func kotak_avatar(induk, pos, ukuran, warna):
	var mi = MeshInstance3D.new()
	var m = BoxMesh.new()
	m.size = ukuran
	mi.mesh = m
	mi.position = pos
	var mat = StandardMaterial3D.new()
	mat.albedo_color = warna
	mi.material_override = mat
	induk.add_child(mi)
	return mi

func buat_avatar(induk, warna_baju, warna_kaki):
	kotak_avatar(induk, Vector3(0, 2.6, 0), Vector3(1.1, 1.1, 1.1), Color(1, 0.85, 0.2))
	kotak_avatar(induk, Vector3(0, 1.45, 0), Vector3(1.6, 1.3, 0.8), warna_baju)
	kotak_avatar(induk, Vector3(-1.05, 1.45, 0), Vector3(0.5, 1.3, 0.5), Color(1, 0.85, 0.2))
	kotak_avatar(induk, Vector3(1.05, 1.45, 0), Vector3(0.5, 1.3, 0.5), Color(1, 0.85, 0.2))
	kotak_avatar(induk, Vector3(-0.4, 0.4, 0), Vector3(0.6, 0.8, 0.6), warna_kaki)
	kotak_avatar(induk, Vector3(0.4, 0.4, 0), Vector3(0.6, 0.8, 0.6), warna_kaki)
	kotak_avatar(induk, Vector3(-0.25, 2.75, -0.56), Vector3(0.15, 0.2, 0.05), Color.BLACK)
	kotak_avatar(induk, Vector3(0.25, 2.75, -0.56), Vector3(0.15, 0.2, 0.05), Color.BLACK)

func buat_tombol_play():
	play_panel = Panel.new()
	play_panel.position = Vector2(220, 585)
	play_panel.size = Vector2(840, 135)
	add_child(play_panel)
	play_panel.visible = false
	play_label = Label.new()
	play_label.position = Vector2(10, 5)
	play_label.text = "Health: 100  Koin: 0  Level: 1"
	play_panel.add_child(play_label)
	var box = HBoxContainer.new()
	box.position = Vector2(10, 35)
	box.size = Vector2(820, 45)
	play_panel.add_child(box)
	tombol_tahan(box, "Kiri", Vector3(-1, 0, 0))
	tombol_tahan(box, "Maju", Vector3(0, 0, -1))
	tombol_tahan(box, "Mundur", Vector3(0, 0, 1))
	tombol_tahan(box, "Kanan", Vector3(1, 0, 0))
	var lompat = Button.new()
	lompat.text = "Lompat"
	lompat.button_down.connect(func(): lompat_flag = true)
	lompat.button_up.connect(func(): lompat_flag = false)
	box.add_child(lompat)
	var lari = Button.new()
	lari.text = "Lari"
	lari.button_down.connect(func(): lari_flag = true)
	lari.button_up.connect(func(): lari_flag = false)
	box.add_child(lari)
	tombol_baru(box, "Terbang", func(): terbang_flag = not terbang_flag; beri_tahu("Terbang: " + str(terbang_flag)))
	tombol_baru(box, "Serang", serang)
	tombol_baru(box, "Heal", func(): ubah_health(25))
	tombol_baru(box, "Reset", respawn_player)
	var box2 = HBoxContainer.new()
	box2.position = Vector2(10, 88)
	box2.size = Vector2(820, 40)
	play_panel.add_child(box2)
	tombol_baru(box2, "Kamera Dekat", func(): jarak_kamera = 8.0; update_kamera())
	tombol_baru(box2, "Kamera Jauh", func(): jarak_kamera = 24.0; update_kamera())
	tombol_baru(box2, "First Person", func(): jarak_kamera = 2.0; update_kamera())
	tombol_baru(box2, "Tambah GUI Teks", func(): buat_gui_teks("Halo pemain"))
	tombol_baru(box2, "Tambah GUI Tombol", buat_gui_tombol)
	tombol_baru(box2, "Hapus GUI", hapus_gui)
	tombol_baru(box2, "Spawn NPC", buat_npc)
	tombol_baru(box2, "NPC Ikut", func(): npc_ikut = not npc_ikut)

func tombol_tahan(parent, teks, arah):
	var b = Button.new()
	b.text = teks
	b.custom_minimum_size = Vector2(80, 45)
	b.button_down.connect(func(): arah_jalan += arah)
	b.button_up.connect(func(): arah_jalan -= arah)
	parent.add_child(b)
	return b

func cari_spawn():
	for obj in objects:
		if obj.name.begins_with("Spawn"):
			return obj.position + Vector3(0, 3, 0)
	return Vector3(0, 4, 0)

func mulai_play():
	if mode_play:
		return
	mode_play = true
	settings_panel.visible = false
	terrain_panel.visible = false
	script_panel.visible = false
	fitur_panel.visible = false
	play_panel.visible = true
	health = 100
	respawn_pos = cari_spawn()
	player = CharacterBody3D.new()
	player.position = respawn_pos
	player.collision_layer = 4
	player.collision_mask = 1
	var shape = CollisionShape3D.new()
	var kapsul = CapsuleShape3D.new()
	kapsul.radius = 0.7
	kapsul.height = 3.2
	shape.shape = kapsul
	shape.position = Vector3(0, 1.6, 0)
	player.add_child(shape)
	buat_avatar(player, Color.BLUE, Color.GREEN)
	world.add_child(player)
	jarak_kamera = 18.0
	update_kamera()
	update_play_label()
	beri_tahu("Play Mode, pakai tombol atau WASD + Spasi")

func stop_play():
	mode_play = false
	play_panel.visible = false
	if player and is_instance_valid(player):
		player.queue_free()
	player = null
	arah_jalan = Vector3.ZERO
	camera_pivot.position = Vector3.ZERO
	jarak_kamera = 38.0
	update_kamera()
	beri_tahu("Stop, kembali ke Editor")

func update_play_label():
	if play_label:
		play_label.text = "Health: " + str(health) + "  Koin: " + str(coins) + "  Level: " + str(level)

func ubah_health(jumlah):
	health = clamp(health + jumlah, 0, 100)
	update_play_label()
	if health <= 0:
		beri_tahu("Kamu kalah, respawn")
		respawn_player()

func respawn_player():
	if player:
		health = 100
		player.global_position = respawn_pos
		player.velocity = Vector3.ZERO
		update_play_label()

func serang():
	bunyi_nada(180)
	if npc_ref and player and npc_ref.global_position.distance_to(player.global_position) < 6:
		npc_ref.global_position += (npc_ref.global_position - player.global_position).normalized() * 5 + Vector3(0, 2, 0)
		beri_tahu("NPC kena serang")
	for obj in objects:
		if player and is_instance_valid(obj) and not obj.get_meta("anchored") and obj.global_position.distance_to(player.global_position) < 7:
			kecepatan_objek[obj] = Vector3(randf_range(-4, 4), 10, randf_range(-4, 4))

func buat_npc():
	if npc_ref and is_instance_valid(npc_ref):
		npc_ref.queue_free()
	npc_ref = Node3D.new()
	npc_ref.position = Vector3(randf_range(-10, 10), 0.2, randf_range(-10, 10))
	buat_avatar(npc_ref, Color.RED, Color.BLACK)
	world.add_child(npc_ref)
	npc_target = npc_ref.position
	beri_tahu("NPC muncul")

func buat_gui_teks(teks):
	var label = Label.new()
	label.text = teks if teks != "" else "Teks"
	label.position = Vector2(480, 80 + gui_items.size() * 35)
	label.add_theme_font_size_override("font_size", 28)
	add_child(label)
	gui_items.append(label)

func buat_gui_tombol():
	var b = Button.new()
	b.text = "Klik dapat koin"
	b.position = Vector2(560, 140 + gui_items.size() * 45)
	b.size = Vector2(180, 40)
	b.pressed.connect(func():
		coins += 1
		update_play_label()
		bunyi_nada(880))
	add_child(b)
	gui_items.append(b)

func hapus_gui():
	for item in gui_items:
		if is_instance_valid(item):
			item.queue_free()
	gui_items.clear()

func _physics_process(delta):
	physics_benda(delta)
	physics_npc(delta)
	if not mode_play or not player or not is_instance_valid(player):
		return
	sentuh_timer = max(0, sentuh_timer - delta)
	portal_timer = max(0, portal_timer - delta)
	boost_timer = max(0, boost_timer - delta)
	var input_dir = arah_jalan
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.z -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.z += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1
	input_dir = input_dir.limit_length(1)
	var maju = Vector3(-sin(yaw), 0, -cos(yaw))
	var kanan = Vector3(cos(yaw), 0, -sin(yaw))
	var arah = (kanan * input_dir.x - maju * input_dir.z)
	var kecepatan = float(kontrol.get("walkspeed", 16))
	if lari_flag or Input.is_key_pressed(KEY_SHIFT):
		kecepatan *= 1.8
	if boost_timer > 0:
		kecepatan *= 2.2
	var gravitasi = float(kontrol.get("gravity", 30))
	var di_air = cek_di_air()
	if terbang_flag:
		player.velocity.x = arah.x * kecepatan
		player.velocity.z = arah.z * kecepatan
		player.velocity.y = 12 if lompat_flag else 0
	else:
		player.velocity.x = arah.x * kecepatan
		player.velocity.z = arah.z * kecepatan
		if di_air:
			player.velocity.y -= gravitasi * 0.25 * delta
			if lompat_flag:
				player.velocity.y = 8
		else:
			player.velocity.y -= gravitasi * delta
			if (lompat_flag or Input.is_key_pressed(KEY_SPACE)) and player.is_on_floor():
				player.velocity.y = float(kontrol.get("jumppower", 28))
				bunyi_nada(520)
	if arah.length() > 0.1:
		player.rotation.y = atan2(-arah.x, -arah.z)
	player.move_and_slide()
	camera_pivot.position = camera_pivot.position.lerp(player.global_position + Vector3(0, 3, 0), delta * 8)
	if player.global_position.y < -25:
		ubah_health(-100)
	cek_sentuhan()

func cek_di_air():
	for obj in objects:
		if is_instance_valid(obj) and obj.name.begins_with("Air"):
			var selisih = (player.global_position - obj.global_position).abs()
			if selisih.x < obj.scale.x / 2 and selisih.y < obj.scale.y and selisih.z < obj.scale.z / 2:
				return true
	return false

func cek_sentuhan():
	for obj in objects.duplicate():
		if not is_instance_valid(obj):
			continue
		var jarak = Vector2(player.global_position.x - obj.global_position.x, player.global_position.z - obj.global_position.z).length()
		var beda_y = abs(player.global_position.y - obj.global_position.y)
		if jarak > max(obj.scale.x, obj.scale.z) / 2 + 1.2 or beda_y > obj.scale.y + 3:
			continue
		if obj.name.begins_with("Koin"):
			objects.erase(obj)
			obj.queue_free()
			coins += 1
			if coins % 10 == 0:
				level += 1
				beri_tahu("Level naik: " + str(level))
			update_play_label()
			bunyi_nada(990)
		elif obj.name.begins_with("Checkpoint"):
			var baru = obj.global_position + Vector3(0, 3, 0)
			if respawn_pos != baru:
				respawn_pos = baru
				beri_tahu("Checkpoint tersimpan")
				bunyi_nada(740)
		elif obj.name.begins_with("Portal") and portal_timer <= 0:
			portal_timer = 2
			player.global_position += Vector3(24, 2, 0)
			bunyi_nada(330)
			beri_tahu("Teleport portal")
		elif (obj.name.begins_with("Api") or obj.name.begins_with("Lava")) and sentuh_timer <= 0:
			sentuh_timer = 0.7
			ubah_health(-15)
			beri_tahu("Panas, health berkurang")
		elif obj.name.begins_with("Trampolin"):
			player.velocity.y = 48
			bunyi_nada(660)
		elif obj.name.begins_with("Speed"):
			boost_timer = 3
		elif obj.name.begins_with("Conveyor"):
			player.global_position.x += 0.25
		if event_sentuh != "" and sentuh_timer <= 0 and obj.get_meta("cantouch"):
			sentuh_timer = 2
			jalankan_baris(event_sentuh)

func physics_benda(delta):
	for obj in objects:
		if not is_instance_valid(obj) or obj.get_meta("anchored") or obj.get_meta("terkunci"):
			continue
		var vel = kecepatan_objek.get(obj, Vector3.ZERO)
		vel.y -= float(kontrol.get("gravity", 30)) * delta
		obj.position += vel * delta
		var lantai = obj.scale.y / 2.0
		if obj.position.y < lantai:
			obj.position.y = lantai
			vel.y = -vel.y * 0.45 if abs(vel.y) > 6 else 0
			vel.x *= 0.8
			vel.z *= 0.8
		kecepatan_objek[obj] = vel

func physics_npc(delta):
	if not npc_ref or not is_instance_valid(npc_ref) or npc_ikut:
		return
	npc_timer -= delta
	if npc_timer <= 0:
		npc_timer = randf_range(2, 5)
		npc_target = Vector3(randf_range(-22, 22), 0.2, randf_range(-22, 22))
	var arah = npc_target - npc_ref.global_position
	arah.y = 0
	if arah.length() > 0.5:
		npc_ref.global_position += arah.normalized() * delta * 5
		npc_ref.rotation.y = atan2(-arah.x, -arah.z)

# ===== AKHIR BAGIAN 4, LANJUT BAGIAN 5 DI BAWAH SINI =====# ===== BAGIAN 5: ANIMASI, EFEK, SUARA, SAVE/LOAD, GENERATOR =====
var musik_flag = false
var tween_aktif: Array = []
var timer_hujan: Timer
var timer_salju: Timer
var timer_hari: Timer

func bunyi_nada(frekuensi, durasi = 0.18):
	var pemain = AudioStreamPlayer.new()
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.stereo = false
	var frame = int(22050 * durasi)
	var data = PackedByteArray()
	data.resize(frame * 2)
	for i in frame:
		var waktu = float(i) / 22050.0
		var amplop = 1.0 - float(i) / frame
		var nilai = int(sin(TAU * frekuensi * waktu) * 11000 * amplop)
		data.encode_s16(i * 2, nilai)
	stream.data = data
	pemain.stream = stream
	add_child(pemain)
	pemain.play()
	pemain.finished.connect(pemain.queue_free)

func putar_musik():
	musik_flag = not musik_flag
	beri_tahu("Musik: " + str(musik_flag))
	if not musik_flag:
		return
	var nada = [523, 587, 659, 784, 659, 587, 523, 440, 523, 659, 784, 1046]
	var i = 0
	while musik_flag:
		bunyi_nada(nada[i % nada.size()], 0.35)
		i += 1
		await get_tree().create_timer(0.38).timeout

func suara_koin():
	bunyi_nada(990, 0.12)
	await get_tree().create_timer(0.1).timeout
	bunyi_nada(1320, 0.2)

func suara_menang():
	for f in [523, 659, 784, 1046]:
		bunyi_nada(f, 0.3)
		await get_tree().create_timer(0.22).timeout

func suara_kalah():
	for f in [392, 330, 262, 196]:
		bunyi_nada(f, 0.35)
		await get_tree().create_timer(0.28).timeout

func rekam_keyframe():
	if not selected:
		beri_tahu("Pilih objek dulu")
		return
	keyframes.append({"obj": selected, "pos": selected.position, "rot": selected.rotation_degrees, "ukuran": selected.scale})
	beri_tahu("Keyframe " + str(keyframes.size()) + " terekam")

func putar_keyframe():
	if keyframes.is_empty():
		beri_tahu("Belum ada keyframe")
		return
	var tween = create_tween()
	tween_aktif.append(tween)
	for k in keyframes:
		if is_instance_valid(k["obj"]):
			tween.parallel().tween_property(k["obj"], "position", k["pos"], 0.8)
			tween.parallel().tween_property(k["obj"], "rotation_degrees", k["rot"], 0.8)
			tween.parallel().tween_property(k["obj"], "scale", k["ukuran"], 0.8)
			tween.tween_interval(0.85)
	beri_tahu("Memutar animasi keyframe")

func hapus_keyframe():
	keyframes.clear()
	beri_tahu("Keyframe dihapus")

func stop_animasi():
	for tween in tween_aktif:
		if tween and tween.is_valid():
			tween.kill()
	tween_aktif.clear()
	animasi_putar = false
	animasi_mantul = false

func animasi_pilih(jenis):
	if not selected:
		beri_tahu("Pilih objek dulu")
		return
	var obj = selected
	var tween = create_tween()
	tween_aktif.append(tween)
	match jenis:
		"putar360":
			tween.tween_property(obj, "rotation_degrees:y", obj.rotation_degrees.y + 360, 1.2)
		"lompat":
			var y = obj.position.y
			tween.tween_property(obj, "position:y", y + 5, 0.35)
			tween.tween_property(obj, "position:y", y, 0.35)
		"goyang":
			for i in 4:
				tween.tween_property(obj, "rotation_degrees:z", 18, 0.15)
				tween.tween_property(obj, "rotation_degrees:z", -18, 0.15)
			tween.tween_property(obj, "rotation_degrees:z", 0, 0.15)
		"membesar":
			tween.tween_property(obj, "scale", obj.scale * 1.8, 0.6)
		"mengecil":
			tween.tween_property(obj, "scale", obj.scale * 0.5, 0.6)
		"melayang":
			tween.set_loops()
			var y2 = obj.position.y
			tween.tween_property(obj, "position:y", y2 + 2, 1.0)
			tween.tween_property(obj, "position:y", y2, 1.0)
		"berdenyut":
			tween.set_loops()
			tween.tween_property(obj, "scale", obj.scale * 1.25, 0.4)
			tween.tween_property(obj, "scale", obj.scale, 0.4)
		"hilang":
			obj.set_meta("transparency", 1.0)
			terapkan_material(obj)
		"muncul":
			obj.set_meta("transparency", 0.0)
			terapkan_material(obj)
	beri_tahu("Animasi: " + jenis)

func partikel(pos, ukuran, warna, tujuan, durasi):
	var mi = MeshInstance3D.new()
	var m = BoxMesh.new()
	m.size = ukuran
	mi.mesh = m
	mi.position = pos
	var mat = StandardMaterial3D.new()
	mat.albedo_color = warna
	mat.emission_enabled = true
	mat.emission = warna
	mi.material_override = mat
	world.add_child(mi)
	var tween = create_tween()
	tween.parallel().tween_property(mi, "position", tujuan, durasi)
	tween.parallel().tween_property(mi, "rotation_degrees", Vector3(360, 360, 0), durasi)
	tween.tween_callback(mi.queue_free)

func efek_jatuh(warna, jumlah, ukuran, durasi):
	for i in jumlah:
		var x = randf_range(-30, 30)
		var z = randf_range(-30, 30)
		partikel(Vector3(x, 28, z), ukuran, warna, Vector3(x + randf_range(-3, 3), 0.3, z), randf_range(durasi * 0.7, durasi * 1.3))

func efek_hujan():
	efek_jatuh(Color(0.4, 0.65, 1), 90, Vector3(0.08, 0.8, 0.08), 1.1)

func efek_salju():
	efek_jatuh(Color.WHITE, 70, Vector3(0.25, 0.25, 0.25), 4.0)

func efek_confetti():
	for i in 80:
		var x = randf_range(-20, 20)
		var z = randf_range(-20, 20)
		partikel(Vector3(x, 18, z), Vector3(0.35, 0.1, 0.35), Color(randf(), randf(), randf()), Vector3(x, 0.3, z), randf_range(2, 4))

func efek_bintang():
	atur_langit(Color(0.03, 0.05, 0.15), "Malam")
	for i in 90:
		partikel(Vector3(randf_range(-60, 60), randf_range(25, 45), randf_range(-60, 60)), Vector3(0.3, 0.3, 0.3), Color(1, 0.95, 0.7), Vector3(randf_range(-60, 60), 24, randf_range(-60, 60)), 8)

func efek_asap():
	var pusat = selected.position if selected else Vector3.ZERO
	for i in 35:
		partikel(pusat + Vector3(randf_range(-1, 1), 1, randf_range(-1, 1)), Vector3(0.8, 0.8, 0.8), Color(0.65, 0.65, 0.65, 0.7), pusat + Vector3(randf_range(-3, 3), 12, randf_range(-3, 3)), randf_range(2, 4))

func efek_gelembung():
	for i in 50:
		var x = randf_range(-20, 20)
		var z = randf_range(-20, 20)
		partikel(Vector3(x, 0.5, z), Vector3(0.4, 0.4, 0.4), Color(0.6, 0.9, 1), Vector3(x, 14, z), randf_range(2, 5))

func efek_daun():
	efek_jatuh(Color(0.35, 0.7, 0.25), 60, Vector3(0.4, 0.08, 0.4), 4.5)

func kembang_api():
	for i in 6:
		var pos = Vector3(randf_range(-25, 25), randf_range(18, 30), randf_range(-25, 25))
		ledakan_di(pos)
		await get_tree().create_timer(0.45).timeout

func gempa():
	bunyi_nada(55, 0.8)
	var awal = camera_pivot.position
	var tween = create_tween()
	for i in 14:
		tween.tween_property(camera_pivot, "position", awal + Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)), 0.07)
	tween.tween_property(camera_pivot, "position", awal, 0.1)

func toggle_hujan():
	if not timer_hujan:
		timer_hujan = Timer.new()
		timer_hujan.wait_time = 0.7
		timer_hujan.timeout.connect(efek_hujan)
		add_child(timer_hujan)
	if timer_hujan.is_stopped():
		timer_hujan.start()
		beri_tahu("Hujan nyala")
	else:
		timer_hujan.stop()
		beri_tahu("Hujan mati")

func toggle_salju():
	if not timer_salju:
		timer_salju = Timer.new()
		timer_salju.wait_time = 1.2
		timer_salju.timeout.connect(efek_salju)
		add_child(timer_salju)
	if timer_salju.is_stopped():
		timer_salju.start()
		beri_tahu("Salju nyala")
	else:
		timer_salju.stop()
		beri_tahu("Salju mati")

func toggle_siklus_hari():
	if not timer_hari:
		timer_hari = Timer.new()
		timer_hari.wait_time = 0.4
		timer_hari.timeout.connect(func():
			kontrol["clock"] = fmod(float(kontrol.get("clock", 12)) + 0.25, 24)
			sun_ref.rotation_degrees.x = -180 + float(kontrol["clock"]) * 7.5
			var jam = float(kontrol["clock"])
			if jam > 6 and jam < 17:
				env_ref.background_color = Color(0.53, 0.75, 0.92)
			elif jam >= 17 and jam < 19:
				env_ref.background_color = Color(0.98, 0.55, 0.3)
			else:
				env_ref.background_color = Color(0.03, 0.05, 0.15))
		add_child(timer_hari)
	if timer_hari.is_stopped():
		timer_hari.start()
		beri_tahu("Siklus siang malam nyala")
	else:
		timer_hari.stop()
		beri_tahu("Siklus siang malam mati")

func buat_pelangi():
	catat_undo()
	var warna = [Color.RED, Color.ORANGE, Color.YELLOW, Color.GREEN, Color.BLUE, Color.PURPLE]
	for lapis in warna.size():
		var radius = 22 - lapis * 1.4
		for i in 17:
			var sudut = PI * i / 16.0
			var mi = spawn_kotak("Pelangi", Vector3(cos(sudut) * radius, sin(sudut) * radius, -18), Vector3(2.2, 1.2, 1), warna[lapis])
			mi.rotation_degrees.z = rad_to_deg(sudut) + 90
			mi.set_meta("material", "Neon")
			mi.set_meta("cancollide", false)
			terapkan_material(mi)
	update_explorer()

func buat_awan():
	catat_undo()
	for i in 8:
		var pusat = Vector3(randf_range(-35, 35), randf_range(22, 32), randf_range(-35, 35))
		for j in 4:
			var mi = spawn_kotak("Awan", pusat + Vector3(j * 3 - 4, randf_range(-0.5, 0.5), 0), Vector3(7, 2.5, 5), Color.WHITE, "Bola")
			mi.set_meta("cancollide", false)
			mi.set_meta("transparency", 0.25)
			terapkan_material(mi)
	update_explorer()

func buat_matahari():
	catat_undo()
	var mi = spawn_kotak("Matahari", Vector3(35, 34, -35), Vector3(9, 9, 9), Color(1, 0.85, 0.2), "Bola")
	mi.set_meta("material", "Neon")
	mi.set_meta("cancollide", false)
	terapkan_material(mi)
	update_explorer()

func buat_bulan():
	catat_undo()
	atur_langit(Color(0.03, 0.05, 0.15), "Malam")
	var mi = spawn_kotak("Bulan", Vector3(-35, 34, -35), Vector3(7, 7, 7), Color(0.9, 0.93, 1), "Bola")
	mi.set_meta("material", "Neon")
	mi.set_meta("cancollide", false)
	terapkan_material(mi)
	update_explorer()

func buat_obby():
	catat_undo()
	for i in 14:
		var warna = warna_list[i % warna_list.size()]
		spawn_kotak("Platform", Vector3(i * 7 - 42, 1 + i * 1.2, sin(i) * 8), Vector3(5, 1, 5), warna)
		if i % 3 == 0:
			var koin = spawn_kotak("Koin", Vector3(i * 7 - 42, 3.5 + i * 1.2, sin(i) * 8), Vector3(2, 0.4, 2), Color(1, 0.85, 0), "Koin")
			koin.rotation_degrees.x = 90
			koin.set_meta("material", "Neon")
			terapkan_material(koin)
	spawn_kotak("Checkpoint", Vector3(56, 19, 0), Vector3(7, 1, 7), Color.CYAN)
	spawn_kotak("Trampolin", Vector3(-49, 1, 0), Vector3(5, 1, 5), Color(1, 0.4, 0.7))
	update_explorer()
	beri_tahu("Obby dibuat, tekan Play")

func buat_kota():
	catat_undo()
	spawn_kotak("Jalan", Vector3(0, 0.15, 0), Vector3(70, 0.3, 8), Color(0.15, 0.15, 0.15))
	spawn_kotak("Jalan", Vector3(0, 0.15, 0), Vector3(8, 0.3, 70), Color(0.15, 0.15, 0.15))
	for x in [-24, -12, 12, 24]:
		for z in [-24, -12, 12, 24]:
			var tinggi = randf_range(10, 28)
			spawn_kotak("Gedung", Vector3(x, tinggi / 2, z), Vector3(8, tinggi, 8), Color(randf_range(0.4, 0.9), randf_range(0.4, 0.9), randf_range(0.5, 1)))
			var jendela = spawn_kotak("Jendela", Vector3(x, tinggi * 0.7, z + 4.1), Vector3(6, tinggi * 0.4, 0.2), Color(1, 0.95, 0.6))
			jendela.set_meta("material", "Neon")
			jendela.set_meta("cancollide", false)
			terapkan_material(jendela)
	for i in range(-30, 31, 12):
		spawn_preset("Lampu")
	update_explorer()
	beri_tahu("Kota dibuat")

func buat_hutan():
	catat_undo()
	for i in 26:
		var o = Vector3(randf_range(-32, 32), 0, randf_range(-32, 32))
		spawn_kotak("Batang", o + Vector3(0, 3, 0), Vector3(1.5, 6, 1.5), Color(0.4, 0.25, 0.1), "Silinder")
		spawn_kotak("Daun", o + Vector3(0, 8, 0), Vector3(randf_range(5, 8), randf_range(5, 8), randf_range(5, 8)), Color(0.12, randf_range(0.45, 0.75), 0.2), "Bola")
	for i in 18:
		spawn_kotak("Bunga", Vector3(randf_range(-32, 32), 0.7, randf_range(-32, 32)), Vector3(0.7, 1.4, 0.7), Color(randf(), randf(), randf()), "Bola")
	update_explorer()
	beri_tahu("Hutan dibuat")

func buat_kastil():
	catat_undo()
	spawn_kotak("Dinding", Vector3(0, 6, -16), Vector3(36, 12, 2), Color(0.6, 0.6, 0.65))
	spawn_kotak("Dinding", Vector3(-16, 6, 0), Vector3(2, 12, 32), Color(0.6, 0.6, 0.65))
	spawn_kotak("Dinding", Vector3(16, 6, 0), Vector3(2, 12, 32), Color(0.6, 0.6, 0.65))
	spawn_kotak("Gerbang", Vector3(-10, 6, 16), Vector3(12, 12, 2), Color(0.6, 0.6, 0.65))
	spawn_kotak("Gerbang", Vector3(10, 6, 16), Vector3(12, 12, 2), Color(0.6, 0.6, 0.65))
	for x in [-16, 16]:
		for z in [-16, 16]:
			spawn_kotak("MenaraKastil", Vector3(x, 10, z), Vector3(7, 20, 7), Color(0.55, 0.55, 0.6), "Silinder")
			spawn_kotak("AtapMenara", Vector3(x, 22, z), Vector3(9, 5, 9), Color(0.65, 0.15, 0.2), "Wedge")
	spawn_kotak("Bendera", Vector3(0, 17, -16), Vector3(6, 3, 0.3), Color.RED)
	update_explorer()
	beri_tahu("Kastil dibuat")

func buat_labirin():
	catat_undo()
	var pola = ["1111111111", "1000100001", "1010101111", "1010001001", "1011101011", "1000101001", "1110101001", "1000001001", "1011111001", "1111111111"]
	for z in pola.size():
		for x in pola[z].length():
			if pola[z][x] == "1":
				spawn_kotak("Labirin", Vector3(x * 6 - 27, 3, z * 6 - 27), Vector3(6, 6, 6), Color(0.25, 0.55, 0.3))
	spawn_kotak("Koin", Vector3(21, 2, 21), Vector3(2, 0.4, 2), Color(1, 0.85, 0), "Koin")
	update_explorer()
	beri_tahu("Labirin dibuat")

func buat_arena():
	catat_undo()
	spawn_kotak("LantaiArena", Vector3(0, 0.4, 0), Vector3(44, 0.8, 44), Color(0.75, 0.65, 0.45))
	for i in 24:
		var sudut = TAU * i / 24.0
		var dinding = spawn_kotak("DindingArena", Vector3(cos(sudut) * 22, 4, sin(sudut) * 22), Vector3(6, 8, 1.5), Color(0.65, 0.3, 0.2))
		dinding.rotation_degrees.y = -rad_to_deg(sudut)
	spawn_kotak("Podium", Vector3(0, 2, 0), Vector3(8, 3, 8), Color(1, 0.85, 0))
	update_explorer()
	beri_tahu("Arena dibuat")

func data_simpan():
	var daftar = []
	for obj in objects:
		if is_instance_valid(obj):
			var w: Color = obj.get_meta("warna")
			daftar.append({"nama": obj.name, "tipe": obj.get_meta("tipe"), "pos": [obj.position.x, obj.position.y, obj.position.z], "ukuran": [obj.scale.x, obj.scale.y, obj.scale.z], "rot": [obj.rotation_degrees.x, obj.rotation_degrees.y, obj.rotation_degrees.z], "warna": [w.r, w.g, w.b], "material": obj.get_meta("material"), "transp": obj.get_meta("transparency"), "anchored": obj.get_meta("anchored"), "collide": obj.get_meta("cancollide"), "terkunci": obj.get_meta("terkunci")})
	var langit = env_ref.background_color
	return {"versi": 1, "koin": coins, "level": level, "langit": [langit.r, langit.g, langit.b], "objects": daftar}

func terapkan_data(data):
	coins = int(data.get("koin", 0))
	level = int(data.get("level", 1))
	var langit = data.get("langit", [0.53, 0.75, 0.92])
	env_ref.background_color = Color(langit[0], langit[1], langit[2])
	var daftar = []
	for d in data.get("objects", []):
		daftar.append({"nama": d["nama"], "tipe": d["tipe"], "pos": Vector3(d["pos"][0], d["pos"][1], d["pos"][2]), "ukuran": Vector3(d["ukuran"][0], d["ukuran"][1], d["ukuran"][2]), "rot": Vector3(d["rot"][0], d["rot"][1], d["rot"][2]), "warna": Color(d["warna"][0], d["warna"][1], d["warna"][2]), "material": d["material"], "transp": d["transp"], "anchored": d["anchored"], "collide": d["collide"], "terkunci": d["terkunci"]})
	if not daftar.is_empty():
		pulihkan(daftar)

func simpan_slot(slot):
	var file = FileAccess.open("user://save" + str(slot) + ".json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data_simpan()))
		beri_tahu("Tersimpan di Slot " + str(slot))
		bunyi_nada(740)

func muat_slot(slot):
	var path = "user://save" + str(slot) + ".json"
	if not FileAccess.file_exists(path):
		beri_tahu("Slot " + str(slot) + " kosong")
		return
	var teks = FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(teks)
	if data is Dictionary:
		terapkan_data(data)
		beri_tahu("Dimuat dari Slot " + str(slot))

func hapus_slot(slot):
	DirAccess.remove_absolute("user://save" + str(slot) + ".json")
	beri_tahu("Slot " + str(slot) + " dihapus")

func simpan():
	simpan_slot(1)

func muat_simpanan():
	muat_slot(1)
	var timer = Timer.new()
	timer.wait_time = 60
	timer.autostart = true
	timer.timeout.connect(func(): simpan_slot(0))
	add_child(timer)

func ekspor_clipboard():
	DisplayServer.clipboard_set(JSON.stringify(data_simpan()))
	beri_tahu("Data game disalin, bisa ditempel ke teman")

func impor_clipboard():
	var data = JSON.parse_string(DisplayServer.clipboard_get())
	if data is Dictionary:
		catat_undo()
		terapkan_data(data)
		beri_tahu("Data game diimpor")
	else:
		beri_tahu("Clipboard bukan data game")

# ===== AKHIR BAGIAN 5, LANJUT BAGIAN 6 DI BAWAH SINI =====# ===== BAGIAN 6: FITUR BESAR, PUBLISH LOKAL, PENUTUP =====
var fitur_info: Label
var publish_name: LineEdit
var publish_desc: LineEdit

func judul_fitur(teks):
	var label = Label.new()
	label.text = "== " + teks + " =="
	fitur_box.add_child(label)

func set_material_cepat(bahan):
	material_index = material_list.find(bahan)
	if selected:
		catat_undo()
		selected.set_meta("material", bahan)
		terapkan_material(selected)
	beri_tahu("Material: " + bahan)

func set_warna_cepat(warna):
	if selected:
		catat_undo()
		selected.set_meta("warna", warna)
		terapkan_material(selected)

func ukuran_cepat(faktor):
	if selected:
		catat_undo()
		selected.scale = (selected.scale * faktor).clamp(Vector3(0.1, 0.1, 0.1), Vector3(200, 200, 200))
		isi_properties()

func set_kontrol(kunci, nilai):
	kontrol[kunci] = nilai
	beri_tahu(kunci + ": " + str(nilai))

func info_game():
	var teks = "Objek: " + str(objects.size()) + " | Koin: " + str(coins) + " | Level: " + str(level) + " | Keyframe: " + str(keyframes.size())
	if fitur_info:
		fitur_info.text = teks
	beri_tahu(teks)

func publish_lokal():
	var nama_game = publish_name.text.strip_edges()
	if nama_game == "":
		nama_game = "Game Saya"
	simpan_slot(1)
	var data = {"nama": nama_game, "deskripsi": publish_desc.text, "koin": coins, "level": level, "objek": objects.size()}
	var file = FileAccess.open("user://publish.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
	var sub = viewport_container.get_child(0) as SubViewport
	if sub:
		var gambar = sub.get_texture().get_image()
		if gambar:
			gambar.save_png("user://thumbnail.png")
	beri_tahu("Publish lokal berhasil: " + nama_game)
	suara_menang()

func lihat_publish():
	if not FileAccess.file_exists("user://publish.json"):
		beri_tahu("Belum pernah publish")
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string("user://publish.json"))
	if data is Dictionary:
		var teks = str(data.get("nama", "-")) + " | " + str(data.get("deskripsi", "")) + " | Objek: " + str(data.get("objek", 0))
		fitur_info.text = teks
		beri_tahu(teks)

func tes_http():
	if not allow_http:
		beri_tahu("Nyalakan Allow HTTP di Settings dulu")
		return
	if not http_request:
		http_request = HTTPRequest.new()
		add_child(http_request)
		http_request.request_completed.connect(func(hasil, kode, header, body):
			beri_tahu("HTTP selesai, kode: " + str(kode)))
	var err = http_request.request("https://example.com")
	beri_tahu("HTTP dikirim..." if err == OK else "HTTP gagal dimulai")

func map_acak():
	var pilihan = [buat_obby, buat_kota, buat_hutan, buat_kastil, buat_labirin, buat_arena]
	pilihan[randi() % pilihan.size()].call()

func preset_acak():
	var daftar = ["Rumah", "Mobil", "Pohon", "Menara", "Jembatan", "Tangga", "Portal", "Api", "Air", "Gunung", "Lampu", "Dummy", "Robot"]
	spawn_preset(daftar[randi() % daftar.size()])

func buat_isi_fitur():
	fitur_info = Label.new()
	fitur_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fitur_info.text = "Pilih fitur di bawah ini"
	fitur_box.add_child(fitur_info)
	judul_fitur("Publish Lokal")
	publish_name = LineEdit.new()
	publish_name.placeholder_text = "Nama game"
	fitur_box.add_child(publish_name)
	publish_desc = LineEdit.new()
	publish_desc.placeholder_text = "Deskripsi game"
	fitur_box.add_child(publish_desc)
	tombol_baru(fitur_box, "Publish + Thumbnail", publish_lokal)
	tombol_baru(fitur_box, "Lihat Info Publish", lihat_publish)
	tombol_baru(fitur_box, "Statistik Game", info_game)
	tombol_baru(fitur_box, "Tes HTTP", tes_http)
	judul_fitur("Generator Map")
	tombol_baru(fitur_box, "Buat Obby", buat_obby)
	tombol_baru(fitur_box, "Buat Kota", buat_kota)
	tombol_baru(fitur_box, "Buat Hutan", buat_hutan)
	tombol_baru(fitur_box, "Buat Kastil", buat_kastil)
	tombol_baru(fitur_box, "Buat Labirin", buat_labirin)
	tombol_baru(fitur_box, "Buat Arena", buat_arena)
	tombol_baru(fitur_box, "Map Acak", map_acak)
	tombol_baru(fitur_box, "Preset Acak", preset_acak)
	judul_fitur("Langit dan Cuaca")
	tombol_baru(fitur_box, "Pelangi", buat_pelangi)
	tombol_baru(fitur_box, "Awan", buat_awan)
	tombol_baru(fitur_box, "Matahari", buat_matahari)
	tombol_baru(fitur_box, "Bulan", buat_bulan)
	tombol_baru(fitur_box, "Bintang", efek_bintang)
	tombol_baru(fitur_box, "Hujan Terus", toggle_hujan)
	tombol_baru(fitur_box, "Salju Terus", toggle_salju)
	tombol_baru(fitur_box, "Siklus Siang Malam", toggle_siklus_hari)
	judul_fitur("Efek")
	tombol_baru(fitur_box, "Hujan", efek_hujan)
	tombol_baru(fitur_box, "Salju", efek_salju)
	tombol_baru(fitur_box, "Confetti", efek_confetti)
	tombol_baru(fitur_box, "Asap", efek_asap)
	tombol_baru(fitur_box, "Gelembung", efek_gelembung)
	tombol_baru(fitur_box, "Daun Jatuh", efek_daun)
	tombol_baru(fitur_box, "Kembang Api", kembang_api)
	tombol_baru(fitur_box, "Gempa", gempa)
	tombol_baru(fitur_box, "Ledakan di Objek", func(): ledakan_di(selected.position if selected else Vector3(0, 3, 0)))
	tombol_baru(fitur_box, "Hujan Koin", func(): hujan_koin(20))
	judul_fitur("Animasi Objek Terpilih")
	tombol_baru(fitur_box, "Rekam Keyframe", rekam_keyframe)
	tombol_baru(fitur_box, "Putar Keyframe", putar_keyframe)
	tombol_baru(fitur_box, "Hapus Keyframe", hapus_keyframe)
	tombol_baru(fitur_box, "Stop Animasi", stop_animasi)
	for jenis in ["putar360", "lompat", "goyang", "membesar", "mengecil", "melayang", "berdenyut", "hilang", "muncul"]:
		tombol_baru(fitur_box, "Animasi " + jenis, animasi_pilih.bind(jenis))
	tombol_baru(fitur_box, "Putar Terus", func(): animasi_putar = not animasi_putar)
	tombol_baru(fitur_box, "Mantul Terus", func(): animasi_mantul = not animasi_mantul)
	judul_fitur("Suara")
	tombol_baru(fitur_box, "Musik On/Off", putar_musik)
	tombol_baru(fitur_box, "Suara Koin", suara_koin)
	tombol_baru(fitur_box, "Suara Menang", suara_menang)
	tombol_baru(fitur_box, "Suara Kalah", suara_kalah)
	for f in [262, 330, 392, 523, 659, 784, 1046]:
		tombol_baru(fitur_box, "Nada " + str(f), bunyi_nada.bind(f))
	judul_fitur("Save dan Load")
	for slot in [1, 2, 3]:
		tombol_baru(fitur_box, "Simpan Slot " + str(slot), simpan_slot.bind(slot))
		tombol_baru(fitur_box, "Muat Slot " + str(slot), muat_slot.bind(slot))
		tombol_baru(fitur_box, "Hapus Slot " + str(slot), hapus_slot.bind(slot))
	tombol_baru(fitur_box, "Ekspor ke Clipboard", ekspor_clipboard)
	tombol_baru(fitur_box, "Impor dari Clipboard", impor_clipboard)
	judul_fitur("Material Cepat")
	for bahan in material_list:
		tombol_baru(fitur_box, bahan, set_material_cepat.bind(bahan))
	judul_fitur("Warna Cepat")
	for i in warna_list.size():
		tombol_baru(fitur_box, "Warna " + str(i + 1), set_warna_cepat.bind(warna_list[i]))
	judul_fitur("Ukuran Cepat")
	tombol_baru(fitur_box, "Setengah", ukuran_cepat.bind(0.5))
	tombol_baru(fitur_box, "Dua Kali", ukuran_cepat.bind(2.0))
	tombol_baru(fitur_box, "Raksasa", ukuran_cepat.bind(4.0))
	judul_fitur("Pemain Cepat")
	tombol_baru(fitur_box, "Speed Normal", set_kontrol.bind("walkspeed", 16))
	tombol_baru(fitur_box, "Speed Cepat", set_kontrol.bind("walkspeed", 32))
	tombol_baru(fitur_box, "Speed Kilat", set_kontrol.bind("walkspeed", 60))
	tombol_baru(fitur_box, "Lompat Normal", set_kontrol.bind("jumppower", 28))
	tombol_baru(fitur_box, "Lompat Tinggi", set_kontrol.bind("jumppower", 55))
	tombol_baru(fitur_box, "Gravitasi Bulan", set_kontrol.bind("gravity", 8))
	tombol_baru(fitur_box, "Gravitasi Normal", set_kontrol.bind("gravity", 30))
	tombol_baru(fitur_box, "Gravitasi Berat", set_kontrol.bind("gravity", 60))
	tombol_baru(fitur_box, "Health Penuh", func(): health = 100; update_play_label())
	tombol_baru(fitur_box, "Koin +10", func(): coins += 10; update_play_label())
	tombol_baru(fitur_box, "Level +1", func(): level += 1; update_play_label())
	tombol_baru(fitur_box, "Reset Koin dan Level", func(): coins = 0; level = 1; update_play_label())
	judul_fitur("Bantuan")
	var bantuan = Label.new()
	bantuan.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bantuan.text = "Klik objek buat milih. Seret layar buat putar kamera. Explorer di kanan atas, Properties di kanan bawah. Toolbox di kiri bawah. Tombol atas: Move, Rotate, Scale, Settings, Terrain, Script, Fitur. Tekan Play buat main, Stop buat balik edit, Save buat simpan."
	fitur_box.add_child(bantuan)
	tombol_baru(fitur_box, "Tutup Fitur", toggle_fitur)

# ===== SELESAI, BAGIAN 1 SAMPAI 6 SUDAH LENGKAP =====
