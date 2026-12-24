extends Node3D

# ===== BAGIAN 1: FONDASI, UI POJOK, MENU, DUNIA =====
var objects = []
var selected: MeshInstance3D
var camera: Camera3D
var sun_ref: DirectionalLight3D
var env_ref: Environment
var dunia: Node3D
var ui: CanvasLayer
var info_label: Label
var explorer_box: VBoxContainer
var explorer_panel: Panel
var properties_label: Label
var properties_panel: Panel
var menu_panel: ColorRect
var mode_play = false
var player: CharacterBody3D
var player_mesh: MeshInstance3D
var lantai_body: StaticBody3D
var kontrol = {"walkspeed": 16.0, "jumppower": 28.0, "gravity": 30.0, "loadstring": false}
var allow_http = false
var grid_snap = 1.0
var rotate_snap = 15.0
var tool_aktif = "select"
var undo_stack = []
var redo_stack = []
var script_vars = {}
var script_panel: Panel
var script_box: VBoxContainer
var settings_panel: Panel
var settings_box: VBoxContainer
var fitur_panel: Panel
var fitur_box: VBoxContainer
var terrain_panel: Panel
var ai_panel: Panel
var profil_panel: Panel
var export_panel: Panel
var publish_panel: Panel
var hujan_aktif = false
var salju_aktif = false
var siklus_hari = false
var waktu_hari = 12.0
var musik_player: AudioStreamPlayer
var bunyi_player: AudioStreamPlayer
var cam_yaw = 45.0
var cam_pitch = -30.0
var cam_focus = Vector3(0, 2, 0)
var cam_distance = 34.0
var joy_gerak = Vector2.ZERO
var mau_lompat = false
var jump_btn: Button
var sentuhan = {}
var jarak_cubit = 0.0

func _ready():
	buat_dunia()
	buat_ui()
	update_explorer()
	beri_tahu("Studio siap bro")
	pasang_foto_menu()

func panggil_fungsi(nama):
	if has_method(nama):
		call(nama)
	else:
		beri_tahu("Fitur ini ada di bagian berikutnya")

func beri_tahu(teks):
	if info_label:
		info_label.text = teks

func tombol_baru(parent, teks, fungsi):
	var tombol = Button.new()
	tombol.text = teks
	tombol.custom_minimum_size.y = 38
	tombol.pressed.connect(fungsi)
	parent.add_child(tombol)
	return tombol

func panel_baru(posisi, ukuran, judul):
	var panel = Panel.new()
	panel.position = posisi
	panel.size = ukuran
	ui.add_child(panel)
	var scroll = ScrollContainer.new()
	scroll.position = Vector2(8, 8)
	scroll.size = ukuran - Vector2(16, 16)
	panel.add_child(scroll)
	var box = VBoxContainer.new()
	box.custom_minimum_size.x = ukuran.x - 36
	scroll.add_child(box)
	var label = Label.new()
	label.text = judul
	box.add_child(label)
	return box

func buat_dunia():
	dunia = Node3D.new()
	dunia.name = "Workspace"
	add_child(dunia)
	env_ref = Environment.new()
	env_ref.background_mode = Environment.BG_COLOR
	env_ref.background_color = Color(0.53, 0.75, 0.92)
	env_ref.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_ref.ambient_light_color = Color(1, 1, 1)
	env_ref.ambient_light_energy = 0.7
	var we = WorldEnvironment.new()
	we.environment = env_ref
	add_child(we)
	sun_ref = DirectionalLight3D.new()
	sun_ref.rotation_degrees = Vector3(-50, -30, 0)
	sun_ref.shadow_enabled = true
	add_child(sun_ref)
	camera = Camera3D.new()
	camera.position = Vector3(20, 18, 20)
	add_child(camera)
	camera.current = true
	camera.look_at(Vector3.ZERO)
	var baseplate = buat_mesh("Baseplate", "Part", Vector3(0, -0.5, 0), Vector3(64, 1, 64), Color(0.25, 0.65, 0.25), true)
	baseplate.set_meta("material", "Grass")
	terapkan_material(baseplate)
	var spawn = buat_mesh("SpawnLocation", "Part", Vector3(0, 0.25, 0), Vector3(6, 0.5, 6), Color(0.6, 0.6, 0.6), true)
	spawn.set_meta("material", "Concrete")
	terapkan_material(spawn)

func buat_ui():
	ui = CanvasLayer.new()
	add_child(ui)
	var kiri = HBoxContainer.new()
	kiri.position = Vector2(8, 8)
	ui.add_child(kiri)
	tombol_baru(kiri, "Menu", tampil_menu_awal)
	tombol_baru(kiri, "Play", func(): panggil_fungsi("toggle_play"))
	tombol_baru(kiri, "Fitur", func(): panggil_fungsi("toggle_fitur"))
	var kanan = HBoxContainer.new()
	kanan.position = Vector2(760, 8)
	ui.add_child(kanan)
	tombol_baru(kanan, "AI", func(): panggil_fungsi("tampil_ai"))
	tombol_baru(kanan, "Script", func(): panggil_fungsi("tampil_script"))
	tombol_baru(kanan, "Login", func(): panggil_fungsi("tampil_profil"))
	tombol_baru(kanan, "Settings", func(): panggil_fungsi("toggle_settings"))
	tombol_baru(kanan, "Explorer", func(): explorer_panel.visible = not explorer_panel.visible)
	info_label = Label.new()
	info_label.position = Vector2(210, 690)
	ui.add_child(info_label)
	explorer_box = panel_baru(Vector2(1070, 55), Vector2(200, 260), "Explorer")
	explorer_panel = explorer_box.get_parent().get_parent()
	explorer_panel.visible = false
	properties_label = Label.new()
	properties_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var prop_box = panel_baru(Vector2(1070, 325), Vector2(200, 200), "Properties")
	properties_panel = prop_box.get_parent().get_parent()
	properties_panel.visible = false
	prop_box.add_child(properties_label)
	properties_label.text = "Klik objek di Explorer"
	buat_kontrol_hp()
	tampil_menu_awal()

func buat_kontrol_hp():
	var posisi = {"Atas": Vector2(76, 548), "Bawah": Vector2(76, 656), "Kiri": Vector2(16, 602), "Kanan": Vector2(136, 602)}
	for nama in posisi.keys():
		var tombol = Button.new()
		tombol.text = nama
		tombol.position = posisi[nama]
		tombol.size = Vector2(58, 52)
		ui.add_child(tombol)
		var n = nama
		tombol.button_down.connect(func():
			match n:
				"Atas": joy_gerak.y = -1
				"Bawah": joy_gerak.y = 1
				"Kiri": joy_gerak.x = -1
				"Kanan": joy_gerak.x = 1)
		tombol.button_up.connect(func():
			match n:
				"Atas", "Bawah": joy_gerak.y = 0
				"Kiri", "Kanan": joy_gerak.x = 0)
	jump_btn = Button.new()
	jump_btn.text = "Lompat"
	jump_btn.position = Vector2(1170, 620)
	jump_btn.size = Vector2(92, 64)
	jump_btn.visible = false
	ui.add_child(jump_btn)
	jump_btn.button_down.connect(func(): mau_lompat = true)
	jump_btn.button_up.connect(func(): mau_lompat = false)

func tampil_menu_awal():
	if not menu_panel:
		menu_panel = ColorRect.new()
		menu_panel.color = Color(0.1, 0.35, 0.7)
		menu_panel.size = Vector2(1280, 720)
		ui.add_child(menu_panel)
		var box = VBoxContainer.new()
		box.position = Vector2(440, 180)
		box.custom_minimum_size.x = 400
		menu_panel.add_child(box)
		var judul = Label.new()
		judul.text = "Studio HP Indonesia"
		judul.add_theme_font_size_override("font_size", 40)
		box.add_child(judul)
		var sub = Label.new()
		sub.text = "Bikin game Roblox dari HP, bahasa Indonesia"
		box.add_child(sub)
		tombol_baru(box, "Buat Place Baru", tutup_menu_awal)
		tombol_baru(box, "Lanjutkan Edit", tutup_menu_awal)
		tombol_baru(box, "Login Roblox", func():
			tutup_menu_awal()
			panggil_fungsi("tampil_profil"))
		tombol_baru(box, "Settings", func():
			tutup_menu_awal()
			panggil_fungsi("toggle_settings"))
	menu_panel.visible = true
	menu_panel.move_to_front()

func tutup_menu_awal():
	menu_panel.visible = false
	camera.current = true
	beri_tahu("Place siap bro, selamat ngedit")

func nama_unik(dasar):
	var nama = dasar
	var nomor = 1
	while dunia.has_node(nama):
		nomor += 1
		nama = dasar + str(nomor)
	return nama

func buat_mesh(nama, bentuk, posisi, ukuran, warna, anchored):
	var mi = MeshInstance3D.new()
	mi.name = nama
	match bentuk:
		"Bola":
			var mesh = SphereMesh.new()
			mesh.radius = ukuran.x * 0.5
			mesh.height = ukuran.y
			mi.mesh = mesh
		"Silinder":
			var mesh2 = CylinderMesh.new()
			mesh2.top_radius = ukuran.x * 0.5
			mesh2.bottom_radius = ukuran.x * 0.5
			mesh2.height = ukuran.y
			mi.mesh = mesh2
		"Wedge":
			var mesh3 = PrismMesh.new()
			mesh3.size = ukuran
			mi.mesh = mesh3
		_:
			var mesh4 = BoxMesh.new()
			mesh4.size = ukuran
			mi.mesh = mesh4
	mi.position = posisi
	mi.set_meta("shape", bentuk)
	mi.set_meta("anchored", anchored)
	mi.set_meta("cancollide", true)
	mi.set_meta("transparency", 0.0)
	mi.set_meta("material", "Plastic")
	mi.set_meta("warna", warna)
	dunia.add_child(mi)
	objects.append(mi)
	terapkan_material(mi)
	return mi

func terapkan_material(mi):
	var mat = StandardMaterial3D.new()
	var warna = mi.get_meta("warna", Color(1, 0, 0))
	var transparan = float(mi.get_meta("transparency", 0.0))
	warna.a = 1.0 - transparan
	mat.albedo_color = warna
	if transparan > 0.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	match str(mi.get_meta("material", "Plastic")):
		"Neon":
			mat.emission_enabled = true
			mat.emission = warna
			mat.emission_energy_multiplier = 2.0
		"Metal":
			mat.metallic = 0.9
			mat.roughness = 0.25
		"Glass":
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = 0.4
		"Wood":
			mat.roughness = 0.9
		"Concrete":
			mat.roughness = 1.0
	mi.material_override = mat

func update_explorer():
	if not explorer_box:
		return
	for anak in explorer_box.get_children():
		if anak is Button:
			anak.queue_free()
	for obj in objects:
		if is_instance_valid(obj):
			var o = obj
			tombol_baru(explorer_box, o.name, func(): pilih_objek(o))

func pilih_objek(obj):
	selected = obj
	properties_panel.visible = true
	properties_label.text = obj.name + "\nPosisi: " + str(obj.position) + "\nUkuran: " + str(obj.scale)
	if has_method("tampil_properties"):
		call("tampil_properties")

# ===== AKHIR BAGIAN 1 =====# ===== BAGIAN 2: KAMERA EXPLORE, JALAN, PLAY, REQUIRE =====
func _unhandled_input(event):
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			cam_yaw -= event.relative.x * 0.3
			cam_pitch = clamp(cam_pitch - event.relative.y * 0.3, -80, 80)
		if event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			var basis_yaw = Basis(Vector3.UP, deg_to_rad(cam_yaw))
			cam_focus -= basis_yaw * Vector3(event.relative.x, 0, 0) * 0.05
			cam_focus.y += event.relative.y * 0.05
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_distance = clamp(cam_distance * 0.88, 6, 90)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_distance = clamp(cam_distance * 1.12, 6, 90)
	if event is InputEventScreenTouch:
		if event.pressed:
			sentuhan[event.index] = event.position
		else:
			sentuhan.erase(event.index)
			jarak_cubit = 0.0
	if event is InputEventScreenDrag:
		sentuhan[event.index] = event.position
		if sentuhan.size() == 1:
			cam_yaw -= event.relative.x * 0.35
			cam_pitch = clamp(cam_pitch - event.relative.y * 0.35, -80, 80)
		elif sentuhan.size() == 2:
			var titik = sentuhan.values()
			var jarak = titik[0].distance_to(titik[1])
			if jarak_cubit > 0:
				cam_distance = clamp(cam_distance * jarak_cubit / max(jarak, 1.0), 6, 90)
			jarak_cubit = jarak

func _process(delta):
	var arah = Vector3(joy_gerak.x, 0, joy_gerak.y)
	if Input.is_key_pressed(KEY_W):
		arah.z -= 1
	if Input.is_key_pressed(KEY_S):
		arah.z += 1
	if Input.is_key_pressed(KEY_A):
		arah.x -= 1
	if Input.is_key_pressed(KEY_D):
		arah.x += 1
	var basis_yaw = Basis(Vector3.UP, deg_to_rad(cam_yaw))
	if mode_play and player:
		var gerak = basis_yaw * arah
		gerak.y = 0
		if gerak.length() > 0:
			gerak = gerak.normalized()
			player_mesh.rotation.y = atan2(gerak.x, gerak.z)
		player.velocity.x = gerak.x * kontrol["walkspeed"]
		player.velocity.z = gerak.z * kontrol["walkspeed"]
		player.velocity.y -= kontrol["gravity"] * delta
		if (Input.is_key_pressed(KEY_SPACE) or mau_lompat) and player.is_on_floor():
			player.velocity.y = kontrol["jumppower"] * 0.55
		player.move_and_slide()
		if player.position.y < -20:
			player.position = Vector3(0, 4, 0)
			player.velocity = Vector3.ZERO
		cam_focus = player.position + Vector3(0, 3, 0)
		var offset = basis_yaw * Basis(Vector3.RIGHT, deg_to_rad(cam_pitch)) * Vector3(0, 0, 14)
		camera.position = cam_focus + offset
		camera.look_at(cam_focus)
	else:
		var kecepatan = 48.0 if Input.is_key_pressed(KEY_SHIFT) else 20.0
		var gerak2 = basis_yaw * arah
		if Input.is_key_pressed(KEY_E):
			gerak2.y += 1
		if Input.is_key_pressed(KEY_Q):
			gerak2.y -= 1
		cam_focus += gerak2 * kecepatan * delta
		var offset2 = basis_yaw * Basis(Vector3.RIGHT, deg_to_rad(cam_pitch)) * Vector3(0, 0, cam_distance)
		camera.position = cam_focus + offset2
		camera.look_at(cam_focus)
	if siklus_hari:
		waktu_hari = fmod(waktu_hari + delta * 0.2, 24.0)
		sun_ref.rotation_degrees.x = -180.0 + waktu_hari * 7.5

func toggle_play():
	mode_play = not mode_play
	jump_btn.visible = mode_play
	if mode_play:
		lantai_body = StaticBody3D.new()
		var bentuk = CollisionShape3D.new()
		var kotak = BoxShape3D.new()
		kotak.size = Vector3(64, 1, 64)
		bentuk.shape = kotak
		bentuk.position = Vector3(0, -0.5, 0)
		lantai_body.add_child(bentuk)
		add_child(lantai_body)
		player = CharacterBody3D.new()
		player.position = Vector3(0, 4, 0)
		var tabrakan = CollisionShape3D.new()
		var kapsul = CapsuleShape3D.new()
		kapsul.radius = 0.5
		kapsul.height = 2.0
		tabrakan.shape = kapsul
		tabrakan.position.y = 1.0
		player.add_child(tabrakan)
		player_mesh = MeshInstance3D.new()
		var badan = CapsuleMesh.new()
		badan.radius = 0.5
		badan.height = 2.0
		player_mesh.mesh = badan
		player_mesh.position.y = 1.0
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(1, 0.8, 0.2)
		player_mesh.material_override = mat
		player.add_child(player_mesh)
		add_child(player)
		beri_tahu("Play: tombol pojok atau WASD jalan, Lompat di kanan bawah")
	else:
		if player:
			player.queue_free()
			player = null
		if lantai_body:
			lantai_body.queue_free()
			lantai_body = null
		cam_focus = Vector3(0, 2, 0)
		cam_yaw = 45.0
		cam_pitch = -30.0
		cam_distance = 34.0
		beri_tahu("Balik ke Edit")

func require_module(nama):
	if nama.begins_with("http"):
		if not allow_http:
			beri_tahu("Allow HTTP mati, nyalakan di Settings")
			return
		var http = HTTPRequest.new()
		add_child(http)
		if http.request(nama) != OK:
			beri_tahu("Require gagal mulai")
			http.queue_free()
			return
		var hasil = await http.request_completed
		var isi = hasil[3].get_string_from_utf8()
		http.queue_free()
		if hasil[1] == 200 and has_method("jalankan_script_text"):
			call("jalankan_script_text", isi)
		else:
			beri_tahu("Require gagal, kode " + str(hasil[1]))
		return
	var path = "user://modules/" + nama + ".txt"
	if not FileAccess.file_exists(path):
		beri_tahu("Module " + nama + " belum ada, simpan dulu di Script Editor")
		return
	var isi2 = FileAccess.get_file_as_string(path)
	if has_method("jalankan_script_text"):
		call("jalankan_script_text", isi2)
	else:
		beri_tahu("Script Editor ada di Bagian 7")

# ===== AKHIR BAGIAN 2 =====# ===== BAGIAN 3: OBJEK, PRESET, PROPERTIES =====
func bagian(nama, bentuk, posisi, ukuran, warna, material):
	var mi = buat_mesh(nama_unik(nama), bentuk, posisi, ukuran, warna, true)
	mi.set_meta("material", material)
	terapkan_material(mi)
	return mi

func titik_spawn():
	return Vector3(cam_focus.x + randf_range(-6, 6), 0, cam_focus.z + randf_range(-6, 6))

func spawn_part(bentuk):
	if has_method("catat_undo"):
		call("catat_undo")
	var p = titik_spawn()
	var mi = bagian(bentuk, bentuk, Vector3(p.x, 2, p.z), Vector3(4, 4, 4), Color(randf(), randf(), randf()), "Plastic")
	update_explorer()
	pilih_objek(mi)
	beri_tahu(bentuk + " dibuat")

func spawn_preset(nama):
	if has_method("catat_undo"):
		call("catat_undo")
	var p = titik_spawn()
	var utama: MeshInstance3D
	match nama:
		"Rumah":
			utama = bagian("Rumah", "Part", p + Vector3(0, 3, 0), Vector3(10, 6, 10), Color(0.95, 0.85, 0.65), "Concrete")
			var atap = bagian("Atap", "Wedge", p + Vector3(0, 8, 0), Vector3(12, 4, 12), Color(0.75, 0.2, 0.15), "Brick")
			atap.rotation_degrees.y = 90
			bagian("Pintu", "Part", p + Vector3(0, 2, 5.1), Vector3(2.5, 4, 0.3), Color(0.4, 0.25, 0.12), "Wood")
			bagian("Jendela", "Part", p + Vector3(-3, 3.5, 5.1), Vector3(2, 2, 0.3), Color(0.6, 0.85, 1), "Glass")
			bagian("Jendela", "Part", p + Vector3(3, 3.5, 5.1), Vector3(2, 2, 0.3), Color(0.6, 0.85, 1), "Glass")
		"Mobil":
			utama = bagian("Mobil", "Part", p + Vector3(0, 1.2, 0), Vector3(4, 1.6, 8), Color(0.85, 0.1, 0.1), "Metal")
			bagian("Kabin", "Part", p + Vector3(0, 2.6, -0.5), Vector3(3.6, 1.4, 4), Color(0.15, 0.15, 0.2), "Glass")
			for x in [-1.9, 1.9]:
				for z in [-2.6, 2.6]:
					var roda = bagian("Roda", "Silinder", p + Vector3(x, 0.8, z), Vector3(1.6, 0.7, 1.6), Color(0.05, 0.05, 0.05), "Plastic")
					roda.rotation_degrees.z = 90
		"Pohon":
			utama = bagian("Pohon", "Silinder", p + Vector3(0, 3, 0), Vector3(1.4, 6, 1.4), Color(0.4, 0.26, 0.13), "Wood")
			bagian("Daun", "Bola", p + Vector3(0, 8, 0), Vector3(6, 6, 6), Color(0.15, 0.55, 0.2), "Grass")
		"Menara":
			utama = bagian("Menara", "Silinder", p + Vector3(0, 7, 0), Vector3(6, 14, 6), Color(0.6, 0.6, 0.65), "Concrete")
			bagian("AtapMenara", "Wedge", p + Vector3(0, 16, 0), Vector3(8, 4, 8), Color(0.3, 0.2, 0.6), "Brick")
		"Jembatan":
			utama = bagian("Jembatan", "Part", p + Vector3(0, 2, 0), Vector3(6, 1, 24), Color(0.55, 0.38, 0.2), "Wood")
			bagian("Pagar", "Part", p + Vector3(-2.8, 3.2, 0), Vector3(0.4, 1.6, 24), Color(0.4, 0.26, 0.13), "Wood")
			bagian("Pagar", "Part", p + Vector3(2.8, 3.2, 0), Vector3(0.4, 1.6, 24), Color(0.4, 0.26, 0.13), "Wood")
		"Tangga":
			for i in 8:
				var anak = bagian("Tangga", "Part", p + Vector3(0, 0.5 + i, -i * 1.6), Vector3(6, 1, 1.8), Color(0.7, 0.7, 0.72), "Concrete")
				if i == 0:
					utama = anak
		"Koin":
			utama = bagian("Koin", "Silinder", p + Vector3(0, 2.5, 0), Vector3(2.4, 0.4, 2.4), Color(1, 0.85, 0.1), "Neon")
			utama.rotation_degrees.x = 90
		"Checkpoint":
			utama = bagian("Checkpoint", "Part", p + Vector3(0, 0.3, 0), Vector3(6, 0.6, 6), Color(0.2, 0.9, 0.3), "Neon")
		"Portal":
			utama = bagian("Portal", "Part", p + Vector3(0, 5, 0), Vector3(6, 10, 0.6), Color(0.65, 0.2, 1), "Neon")
			utama.set_meta("transparency", 0.35)
			terapkan_material(utama)
			bagian("Bingkai", "Part", p + Vector3(-3.4, 5, 0), Vector3(0.8, 11, 1), Color(0.15, 0.15, 0.2), "Metal")
			bagian("Bingkai", "Part", p + Vector3(3.4, 5, 0), Vector3(0.8, 11, 1), Color(0.15, 0.15, 0.2), "Metal")
		"Api":
			utama = bagian("Api", "Bola", p + Vector3(0, 1.6, 0), Vector3(2.6, 3.4, 2.6), Color(1, 0.45, 0.05), "Neon")
			bagian("KayuApi", "Silinder", p + Vector3(0, 0.4, 0), Vector3(3, 0.7, 3), Color(0.35, 0.2, 0.1), "Wood")
		"Air":
			utama = bagian("Air", "Part", p + Vector3(0, 0.6, 0), Vector3(16, 1.2, 16), Color(0.15, 0.5, 1), "Glass")
		"Gunung":
			utama = bagian("Gunung", "Wedge", p + Vector3(0, 8, 0), Vector3(22, 16, 22), Color(0.45, 0.45, 0.5), "Concrete")
			bagian("SaljuGunung", "Wedge", p + Vector3(0, 14.5, 0), Vector3(8, 4, 8), Color(0.97, 0.98, 1), "Concrete")
		"Lampu":
			utama = bagian("Lampu", "Silinder", p + Vector3(0, 3.5, 0), Vector3(0.5, 7, 0.5), Color(0.2, 0.2, 0.22), "Metal")
			bagian("BolaLampu", "Bola", p + Vector3(0, 7.4, 0), Vector3(1.6, 1.6, 1.6), Color(1, 0.95, 0.6), "Neon")
			var cahaya = OmniLight3D.new()
			cahaya.position = p + Vector3(0, 7.4, 0)
			cahaya.light_energy = 1.2
			cahaya.omni_range = 14
			dunia.add_child(cahaya)
		"Dummy", "Robot":
			var warna_badan = Color(0.9, 0.75, 0.2) if nama == "Dummy" else Color(0.65, 0.68, 0.72)
			var mat_badan = "Plastic" if nama == "Dummy" else "Metal"
			utama = bagian(nama, "Part", p + Vector3(0, 2.6, 0), Vector3(2.2, 2.6, 1.2), warna_badan, mat_badan)
			bagian("Kepala", "Part", p + Vector3(0, 4.8, 0), Vector3(1.6, 1.6, 1.6), warna_badan, mat_badan)
			bagian("Tangan", "Part", p + Vector3(-1.7, 2.8, 0), Vector3(0.9, 2.6, 0.9), warna_badan, mat_badan)
			bagian("Tangan", "Part", p + Vector3(1.7, 2.8, 0), Vector3(0.9, 2.6, 0.9), warna_badan, mat_badan)
			bagian("Kaki", "Part", p + Vector3(-0.6, 0.7, 0), Vector3(0.9, 1.4, 0.9), Color(0.2, 0.35, 0.8), mat_badan)
			bagian("Kaki", "Part", p + Vector3(0.6, 0.7, 0), Vector3(0.9, 1.4, 0.9), Color(0.2, 0.35, 0.8), mat_badan)
			if nama == "Robot":
				bagian("MataRobot", "Part", p + Vector3(0, 5, 0.85), Vector3(1.1, 0.35, 0.1), Color(1, 0.1, 0.1), "Neon")
		_:
			utama = bagian(nama, "Part", p + Vector3(0, 2, 0), Vector3(4, 4, 4), Color(1, 0.4, 0.4), "Plastic")
	update_explorer()
	if utama:
		pilih_objek(utama)
	beri_tahu(nama + " dibuat")
	return utama

func tampil_properties():
	if not selected:
		return
	properties_label.text = selected.name + "\nBentuk: " + str(selected.get_meta("shape", "Part")) + "\nMaterial: " + str(selected.get_meta("material", "Plastic")) + "\nAnchored: " + str(selected.get_meta("anchored", true)) + "\nPosisi: " + str(selected.position.round())
	if script_vars.get("prop_siap", false):
		return
	script_vars["prop_siap"] = true
	var box = properties_label.get_parent()
	tombol_baru(box, "Duplikat", duplikat_objek)
	tombol_baru(box, "Putar", putar_objek)
	tombol_baru(box, "Warna Acak", warna_acak)
	tombol_baru(box, "Ganti Material", ganti_material)
	tombol_baru(box, "Anchored On/Off", toggle_anchored)
	tombol_baru(box, "Hapus Objek", hapus_objek)
	tombol_baru(box, "Tutup Properties", func(): properties_panel.visible = false)

func duplikat_objek():
	if not selected:
		return
	if has_method("catat_undo"):
		call("catat_undo")
	var ukuran = selected.get_aabb().size * selected.scale
	var mi = buat_mesh(nama_unik(selected.name), str(selected.get_meta("shape", "Part")), selected.position + Vector3(5, 0, 0), ukuran, selected.get_meta("warna", Color(1, 0, 0)), bool(selected.get_meta("anchored", true)))
	mi.rotation = selected.rotation
	mi.set_meta("material", selected.get_meta("material", "Plastic"))
	mi.set_meta("transparency", selected.get_meta("transparency", 0.0))
	terapkan_material(mi)
	update_explorer()
	pilih_objek(mi)

func putar_objek():
	if selected:
		selected.rotation_degrees.y += rotate_snap

func warna_acak():
	if selected:
		selected.set_meta("warna", Color(randf(), randf(), randf()))
		terapkan_material(selected)

func ganti_material():
	if not selected:
		return
	var daftar = ["Plastic", "Wood", "Metal", "Glass", "Neon", "Brick", "Concrete", "Grass", "Marble", "Sand"]
	var sekarang = daftar.find(str(selected.get_meta("material", "Plastic")))
	var berikut = daftar[(sekarang + 1) % daftar.size()]
	selected.set_meta("material", berikut)
	terapkan_material(selected)
	tampil_properties()
	beri_tahu("Material: " + berikut)

func toggle_anchored():
	if selected:
		selected.set_meta("anchored", not bool(selected.get_meta("anchored", true)))
		tampil_properties()

func hapus_objek():
	if not selected:
		return
	if selected.name == "Baseplate":
		beri_tahu("Baseplate enggak bisa dihapus bro")
		return
	if has_method("catat_undo"):
		call("catat_undo")
	objects.erase(selected)
	selected.queue_free()
	selected = null
	properties_panel.visible = false
	update_explorer()
	beri_tahu("Objek dihapus")

# ===== AKHIR BAGIAN 3 =====# ===== BAGIAN 4: TOOL EDIT, UNDO, REDO =====
var tool_panel: Panel

func snapshot():
	var data = []
	for obj in objects:
		if is_instance_valid(obj):
			data.append({
				"name": obj.name,
				"shape": str(obj.get_meta("shape", "Part")),
				"pos": obj.position,
				"rot": obj.rotation,
				"size": obj.get_aabb().size * obj.scale,
				"warna": obj.get_meta("warna", Color(1, 0, 0)),
				"material": str(obj.get_meta("material", "Plastic")),
				"anchored": bool(obj.get_meta("anchored", true)),
				"transparency": float(obj.get_meta("transparency", 0.0))
			})
	return data

func pulihkan(data):
	for obj in objects:
		if is_instance_valid(obj):
			obj.queue_free()
	objects.clear()
	selected = null
	for item in data:
		var mi = buat_mesh(item["name"], item["shape"], item["pos"], item["size"], item["warna"], item["anchored"])
		mi.rotation = item["rot"]
		mi.set_meta("material", item["material"])
		mi.set_meta("transparency", item["transparency"])
		terapkan_material(mi)
	properties_panel.visible = false
	update_explorer()

func catat_undo():
	undo_stack.append(snapshot())
	if undo_stack.size() > 30:
		undo_stack.pop_front()
	redo_stack.clear()

func undo():
	if undo_stack.is_empty():
		beri_tahu("Enggak ada yang bisa di-undo")
		return
	redo_stack.append(snapshot())
	pulihkan(undo_stack.pop_back())
	beri_tahu("Undo")

func redo():
	if redo_stack.is_empty():
		beri_tahu("Enggak ada yang bisa di-redo")
		return
	undo_stack.append(snapshot())
	pulihkan(redo_stack.pop_back())
	beri_tahu("Redo")

func geser_objek(arah):
	if not selected:
		beri_tahu("Pilih objek dulu di Explorer")
		return
	selected.position += arah * grid_snap
	tampil_properties()

func ubah_ukuran(faktor):
	if not selected:
		beri_tahu("Pilih objek dulu di Explorer")
		return
	selected.scale *= faktor
	tampil_properties()

func tampil_tool():
	if not tool_panel:
		var box = panel_baru(Vector2(8, 55), Vector2(170, 470), "Tool Edit")
		tool_panel = box.get_parent().get_parent()
		tombol_baru(box, "Geser X-", func(): geser_objek(Vector3(-1, 0, 0)))
		tombol_baru(box, "Geser X+", func(): geser_objek(Vector3(1, 0, 0)))
		tombol_baru(box, "Geser Z-", func(): geser_objek(Vector3(0, 0, -1)))
		tombol_baru(box, "Geser Z+", func(): geser_objek(Vector3(0, 0, 1)))
		tombol_baru(box, "Naik", func(): geser_objek(Vector3(0, 1, 0)))
		tombol_baru(box, "Turun", func(): geser_objek(Vector3(0, -1, 0)))
		tombol_baru(box, "Lebih Besar", func(): ubah_ukuran(1.2))
		tombol_baru(box, "Lebih Kecil", func(): ubah_ukuran(0.85))
		tombol_baru(box, "Putar", putar_objek)
		tombol_baru(box, "Duplikat", duplikat_objek)
		tombol_baru(box, "Hapus", hapus_objek)
		tombol_baru(box, "Undo", undo)
		tombol_baru(box, "Redo", redo)
		tombol_baru(box, "Tutup Tool", func(): tool_panel.visible = false)
	tool_panel.visible = true

func _unhandled_key_input(event):
	if not event.pressed or event.echo:
		return
	if event.ctrl_pressed and event.keycode == KEY_Z:
		undo()
	elif event.ctrl_pressed and event.keycode == KEY_Y:
		redo()
	elif event.ctrl_pressed and event.keycode == KEY_D:
		duplikat_objek()
	elif event.keycode == KEY_DELETE:
		hapus_objek()
	elif event.keycode == KEY_R:
		putar_objek()
	elif event.keycode == KEY_LEFT:
		geser_objek(Vector3(-1, 0, 0))
	elif event.keycode == KEY_RIGHT:
		geser_objek(Vector3(1, 0, 0))
	elif event.keycode == KEY_UP:
		geser_objek(Vector3(0, 0, -1))
	elif event.keycode == KEY_DOWN:
		geser_objek(Vector3(0, 0, 1))
	elif event.keycode == KEY_PAGEUP:
		geser_objek(Vector3(0, 1, 0))
	elif event.keycode == KEY_PAGEDOWN:
		geser_objek(Vector3(0, -1, 0))

# ===== AKHIR BAGIAN 4 =====# ===== BAGIAN 5: GENERATOR DAN TERRAIN =====
func hapus_semua():
	catat_undo()
	var sisa = []
	for obj in objects:
		if is_instance_valid(obj) and obj.name in ["Baseplate", "SpawnLocation"]:
			sisa.append(obj)
		elif is_instance_valid(obj):
			obj.queue_free()
	objects = sisa
	selected = null
	properties_panel.visible = false
	update_explorer()
	beri_tahu("Dunia dibersihkan")

func buat_kota():
	catat_undo()
	bagian("Jalan", "Part", Vector3(0, 0.15, 0), Vector3(10, 0.3, 64), Color(0.15, 0.15, 0.17), "Concrete")
	bagian("Jalan", "Part", Vector3(0, 0.16, 0), Vector3(64, 0.3, 10), Color(0.15, 0.15, 0.17), "Concrete")
	for i in range(-28, 29, 8):
		bagian("GarisJalan", "Part", Vector3(0, 0.35, i), Vector3(0.6, 0.1, 3.5), Color(1, 1, 1), "Neon")
		bagian("GarisJalan", "Part", Vector3(i, 0.36, 0), Vector3(3.5, 0.1, 0.6), Color(1, 1, 1), "Neon")
	var posisi_gedung = [Vector2(-18, -18), Vector2(18, -18), Vector2(-18, 18), Vector2(18, 18), Vector2(-18, 0), Vector2(18, 0)]
	var warna_gedung = [Color(0.85, 0.6, 0.45), Color(0.55, 0.65, 0.85), Color(0.8, 0.8, 0.82), Color(0.65, 0.8, 0.6), Color(0.9, 0.75, 0.5), Color(0.75, 0.55, 0.8)]
	for i in posisi_gedung.size():
		var p = posisi_gedung[i]
		var tinggi = 12.0 + i * 3.0
		bagian("Gedung", "Part", Vector3(p.x, tinggi * 0.5, p.y), Vector3(12, tinggi, 12), warna_gedung[i], "Concrete")
		for lantai in range(3, int(tinggi), 4):
			bagian("JendelaGedung", "Part", Vector3(p.x - 3, lantai, p.y + 6.1), Vector3(2, 2, 0.3), Color(1, 0.95, 0.6), "Neon")
			bagian("JendelaGedung", "Part", Vector3(p.x + 3, lantai, p.y + 6.1), Vector3(2, 2, 0.3), Color(0.65, 0.85, 1), "Glass")
	for x in [-7, 7]:
		for z in [-24, -8, 8, 24]:
			bagian("TiangLampu", "Silinder", Vector3(x, 3.5, z), Vector3(0.5, 7, 0.5), Color(0.2, 0.2, 0.22), "Metal")
			bagian("BolaLampu", "Bola", Vector3(x, 7.4, z), Vector3(1.5, 1.5, 1.5), Color(1, 0.95, 0.6), "Neon")
	update_explorer()
	beri_tahu("Kota jadi bro")

func buat_hutan():
	catat_undo()
	for i in 26:
		var x = randf_range(-29, 29)
		var z = randf_range(-29, 29)
		if abs(x) < 5 and abs(z) < 5:
			continue
		var tinggi = randf_range(4.5, 7.5)
		bagian("Pohon", "Silinder", Vector3(x, tinggi * 0.5, z), Vector3(1.3, tinggi, 1.3), Color(0.4, 0.26, 0.13), "Wood")
		bagian("Daun", "Bola", Vector3(x, tinggi + 2.2, z), Vector3(5.5, 5.5, 5.5), Color(0.12, randf_range(0.4, 0.65), 0.18), "Grass")
	for i in 14:
		bagian("Batu", "Bola", Vector3(randf_range(-29, 29), 0.7, randf_range(-29, 29)), Vector3(randf_range(1.5, 3.5), 1.6, randf_range(1.5, 3.5)), Color(0.5, 0.5, 0.53), "Concrete")
	for i in 24:
		bagian("Bunga", "Bola", Vector3(randf_range(-29, 29), 0.55, randf_range(-29, 29)), Vector3(0.8, 0.8, 0.8), Color(randf(), randf(), randf()), "Neon")
	update_explorer()
	beri_tahu("Hutan jadi bro")

func buat_obby():
	catat_undo()
	var warna = [Color(1, 0.3, 0.3), Color(1, 0.6, 0.1), Color(1, 0.9, 0.2), Color(0.3, 0.9, 0.3), Color(0.2, 0.6, 1), Color(0.65, 0.3, 1)]
	for i in 14:
		var x = sin(i * 0.8) * 12.0
		var z = -i * 4.2
		var y = 1.5 + i * 0.9
		bagian("PlatformObby", "Part", Vector3(x, y, z), Vector3(6, 1, 6), warna[i % warna.size()], "Plastic")
		if i % 3 == 0:
			var koin = bagian("Koin", "Silinder", Vector3(x, y + 2.2, z), Vector3(2.2, 0.4, 2.2), Color(1, 0.85, 0.1), "Neon")
			koin.rotation_degrees.x = 90
		if i == 7:
			bagian("Checkpoint", "Part", Vector3(x, y + 0.8, z), Vector3(6, 0.5, 6), Color(0.2, 0.9, 0.3), "Neon")
	bagian("Finish", "Part", Vector3(sin(14 * 0.8) * 12.0, 15.5, -58.8), Vector3(10, 1, 10), Color(1, 0.85, 0.1), "Neon")
	cam_focus = Vector3(0, 6, -25)
	update_explorer()
	beri_tahu("Obby jadi, Play buat main")

func buat_kastil():
	catat_undo()
	var batu = Color(0.62, 0.62, 0.66)
	bagian("DindingKastil", "Part", Vector3(0, 5, -20), Vector3(42, 10, 3), batu, "Concrete")
	bagian("DindingKastil", "Part", Vector3(-20, 5, 0), Vector3(3, 10, 42), batu, "Concrete")
	bagian("DindingKastil", "Part", Vector3(20, 5, 0), Vector3(3, 10, 42), batu, "Concrete")
	bagian("DindingKastil", "Part", Vector3(-13, 5, 20), Vector3(16, 10, 3), batu, "Concrete")
	bagian("DindingKastil", "Part", Vector3(13, 5, 20), Vector3(16, 10, 3), batu, "Concrete")
	bagian("Gerbang", "Part", Vector3(0, 3.5, 20), Vector3(9, 7, 0.8), Color(0.4, 0.26, 0.13), "Wood")
	for p in [Vector2(-20, -20), Vector2(20, -20), Vector2(-20, 20), Vector2(20, 20)]:
		bagian("MenaraKastil", "Silinder", Vector3(p.x, 9, p.y), Vector3(8, 18, 8), batu, "Concrete")
		bagian("AtapMenara", "Wedge", Vector3(p.x, 20, p.y), Vector3(10, 5, 10), Color(0.65, 0.15, 0.2), "Brick")
	bagian("Istana", "Part", Vector3(0, 7, -10), Vector3(18, 14, 12), Color(0.85, 0.8, 0.72), "Concrete")
	bagian("AtapIstana", "Wedge", Vector3(0, 16.5, -10), Vector3(21, 6, 15), Color(0.3, 0.2, 0.65), "Brick")
	bagian("Bendera", "Part", Vector3(1.8, 21.5, -10), Vector3(3.6, 2, 0.2), Color(0.9, 0.1, 0.15), "Plastic")
	update_explorer()
	beri_tahu("Kastil jadi bro")

func buat_labirin():
	catat_undo()
	var pola = [
		"#########",
		"#...#...#",
		"#.###.#.#",
		"#.#...#.#",
		"#.#.###.#",
		"#...#...#",
		"###.#.###",
		"#.......#",
		"#####.###"
	]
	for baris in pola.size():
		for kolom in pola[baris].length():
			if pola[baris][kolom] == "#":
				bagian("DindingLabirin", "Part", Vector3((kolom - 4) * 6.5, 3, (baris - 4) * 6.5), Vector3(6.5, 6, 6.5), Color(0.25, 0.55, 0.3), "Grass")
	bagian("KoinLabirin", "Silinder", Vector3(19.5, 2.5, -19.5), Vector3(2.4, 0.4, 2.4), Color(1, 0.85, 0.1), "Neon")
	update_explorer()
	beri_tahu("Labirin jadi, cari koinnya")

func buat_arena():
	catat_undo()
	bagian("LantaiArena", "Silinder", Vector3(0, 0.5, 0), Vector3(44, 1, 44), Color(0.75, 0.65, 0.45), "Sand")
	for i in 16:
		var sudut = i * TAU / 16.0
		var p = Vector3(cos(sudut) * 21.0, 3, sin(sudut) * 21.0)
		var dinding = bagian("DindingArena", "Part", p, Vector3(8.5, 6, 1.5), Color(0.6, 0.45, 0.3), "Brick")
		dinding.rotation.y = -sudut + PI * 0.5
	for p in [Vector2(-12, -12), Vector2(12, -12), Vector2(-12, 12), Vector2(12, 12)]:
		bagian("PilarArena", "Silinder", Vector3(p.x, 5, p.y), Vector3(3, 10, 3), Color(0.85, 0.82, 0.75), "Marble")
		bagian("ApiArena", "Bola", Vector3(p.x, 11, p.y), Vector3(2.4, 3, 2.4), Color(1, 0.45, 0.05), "Neon")
	update_explorer()
	beri_tahu("Arena jadi bro")

func tampil_terrain():
	if not terrain_panel:
		var box = panel_baru(Vector2(8, 55), Vector2(190, 420), "Terrain")
		terrain_panel = box.get_parent().get_parent()
		tombol_baru(box, "Gunung", func(): spawn_preset("Gunung"))
		tombol_baru(box, "Bukit", buat_bukit)
		tombol_baru(box, "Sungai", buat_sungai)
		tombol_baru(box, "Pohon Acak", func(): spawn_preset("Pohon"))
		tombol_baru(box, "Batu Acak", buat_batu_acak)
		tombol_baru(box, "Danau", func(): spawn_preset("Air"))
		tombol_baru(box, "Hapus Semua", hapus_semua)
		tombol_baru(box, "Tutup Terrain", func(): terrain_panel.visible = false)
	terrain_panel.visible = true

func buat_bukit():
	catat_undo()
	var p = titik_spawn()
	bagian("Bukit", "Bola", Vector3(p.x, -2, p.z), Vector3(20, 10, 20), Color(0.3, 0.65, 0.3), "Grass")
	update_explorer()

func buat_sungai():
	catat_undo()
	bagian("Sungai", "Part", Vector3(0, 0.35, 12), Vector3(64, 0.7, 8), Color(0.15, 0.5, 1), "Glass")
	update_explorer()

func buat_batu_acak():
	catat_undo()
	for i in 8:
		bagian("Batu", "Bola", Vector3(randf_range(-28, 28), 0.8, randf_range(-28, 28)), Vector3(randf_range(2, 5), randf_range(1.5, 3), randf_range(2, 5)), Color(0.5, 0.5, 0.53), "Concrete")
	update_explorer()

# ===== AKHIR BAGIAN 5 =====# ===== BAGIAN 6: EFEK, LANGIT, SUARA =====
func atur_langit(warna, nama):
	env_ref.background_color = warna
	beri_tahu("Langit " + nama)

func ganti_baseplate(warna):
	for obj in objects:
		if obj.name == "Baseplate":
			obj.set_meta("warna", warna)
			terapkan_material(obj)

func buat_partikel(nama, warna, jumlah, kecepatan, gravitasi, sekali):
	var partikel = GPUParticles3D.new()
	partikel.name = nama
	partikel.amount = jumlah
	partikel.lifetime = 2.5
	partikel.one_shot = sekali
	partikel.explosiveness = 0.9 if sekali else 0.0
	partikel.position = cam_focus + Vector3(0, 22, 0)
	var proses = ParticleProcessMaterial.new()
	proses.direction = Vector3(0, -1, 0)
	proses.spread = 12.0
	proses.initial_velocity_min = kecepatan * 0.8
	proses.initial_velocity_max = kecepatan * 1.2
	proses.gravity = Vector3(0, gravitasi, 0)
	proses.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proses.emission_box_extents = Vector3(28, 1, 28)
	proses.scale_min = 0.12
	proses.scale_max = 0.3
	proses.color = warna
	partikel.process_material = proses
	var mesh = BoxMesh.new()
	mesh.size = Vector3(0.35, 0.35, 0.35)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = warna
	mat.emission_enabled = true
	mat.emission = warna
	mesh.material = mat
	partikel.draw_pass_1 = mesh
	add_child(partikel)
	partikel.emitting = true
	if sekali:
		get_tree().create_timer(4.0).timeout.connect(partikel.queue_free)
	return partikel

func efek_hujan():
	buat_partikel("Hujan", Color(0.45, 0.7, 1), 500, 26.0, -18.0, true)
	beri_tahu("Hujan turun")

func efek_salju():
	buat_partikel("Salju", Color(1, 1, 1), 350, 3.0, -2.0, true)
	beri_tahu("Salju turun")

func toggle_hujan():
	hujan_aktif = not hujan_aktif
	if hujan_aktif:
		script_vars["hujan_node"] = buat_partikel("HujanTerus", Color(0.45, 0.7, 1), 600, 26.0, -18.0, false)
	else:
		var node = script_vars.get("hujan_node")
		if node and is_instance_valid(node):
			node.queue_free()
	beri_tahu("Hujan terus " + ("nyala" if hujan_aktif else "mati"))

func toggle_salju():
	salju_aktif = not salju_aktif
	if salju_aktif:
		script_vars["salju_node"] = buat_partikel("SaljuTerus", Color(1, 1, 1), 400, 3.0, -2.0, false)
	else:
		var node = script_vars.get("salju_node")
		if node and is_instance_valid(node):
			node.queue_free()
	beri_tahu("Salju terus " + ("nyala" if salju_aktif else "mati"))

func toggle_siklus_hari():
	siklus_hari = not siklus_hari
	beri_tahu("Siklus siang malam " + ("nyala" if siklus_hari else "mati"))

func efek_confetti():
	for warna in [Color(1, 0.3, 0.3), Color(1, 0.85, 0.2), Color(0.3, 0.9, 0.4), Color(0.3, 0.6, 1), Color(0.8, 0.4, 1)]:
		buat_partikel("Confetti", warna, 90, 7.0, -7.0, true)
	bunyi_nada(880)

func efek_bintang():
	catat_undo()
	for i in 60:
		bagian("Bintang", "Bola", Vector3(randf_range(-55, 55), randf_range(28, 48), randf_range(-55, 55)), Vector3(0.7, 0.7, 0.7), Color(1, 1, 0.85), "Neon")
	update_explorer()
	beri_tahu("Bintang muncul")

func buat_pelangi():
	catat_undo()
	var warna = [Color(1, 0.2, 0.2), Color(1, 0.55, 0.1), Color(1, 0.9, 0.2), Color(0.3, 0.9, 0.3), Color(0.2, 0.6, 1), Color(0.6, 0.3, 1)]
	for lapis in warna.size():
		var jari = 30.0 - lapis * 1.6
		for i in 17:
			var sudut = PI * i / 16.0
			bagian("Pelangi", "Part", Vector3(cos(sudut) * jari, sin(sudut) * jari, -34), Vector3(3.4, 1.5, 1.5), warna[lapis], "Neon")
	update_explorer()
	beri_tahu("Pelangi jadi")

func buat_awan():
	catat_undo()
	for gugus in 6:
		var pusat = Vector3(randf_range(-42, 42), randf_range(26, 36), randf_range(-42, 42))
		for i in 4:
			bagian("Awan", "Bola", pusat + Vector3(i * 3.2 - 5, randf_range(-0.6, 0.6), randf_range(-1.5, 1.5)), Vector3(7, 3.6, 5), Color(1, 1, 1), "Plastic")
	update_explorer()
	beri_tahu("Awan jadi")

func buat_matahari():
	catat_undo()
	bagian("Matahari", "Bola", Vector3(-38, 36, -42), Vector3(10, 10, 10), Color(1, 0.85, 0.2), "Neon")
	update_explorer()

func buat_bulan():
	catat_undo()
	bagian("Bulan", "Bola", Vector3(38, 36, -42), Vector3(8, 8, 8), Color(0.92, 0.94, 1), "Neon")
	update_explorer()

func kembang_api():
	for warna in [Color(1, 0.3, 0.3), Color(1, 0.85, 0.2), Color(0.4, 0.8, 1)]:
		var partikel = buat_partikel("KembangApi", warna, 160, 16.0, -9.0, true)
		partikel.position = cam_focus + Vector3(randf_range(-18, 18), 30, randf_range(-18, 18))
		var proses = partikel.process_material
		proses.direction = Vector3(0, 1, 0)
		proses.spread = 180.0
		proses.emission_box_extents = Vector3(0.5, 0.5, 0.5)
	bunyi_nada(180)
	beri_tahu("Kembang api")

func gempa():
	var asal = cam_focus
	for i in 24:
		cam_focus = asal + Vector3(randf_range(-1.2, 1.2), randf_range(-0.7, 0.7), randf_range(-1.2, 1.2))
		await get_tree().create_timer(0.05).timeout
	cam_focus = asal
	bunyi_nada(90)
	beri_tahu("Gempa selesai")

func efek_asap():
	buat_partikel("Asap", Color(0.65, 0.65, 0.68), 120, 2.0, 1.5, true)

func efek_gelembung():
	buat_partikel("Gelembung", Color(0.65, 0.9, 1), 160, 2.5, 2.0, true)

func efek_daun():
	buat_partikel("Daun", Color(0.35, 0.8, 0.3), 180, 3.5, -3.0, true)

func hujan_koin(jumlah):
	catat_undo()
	for i in jumlah:
		var koin = bagian("Koin", "Silinder", Vector3(randf_range(-24, 24), randf_range(3, 14), randf_range(-24, 24)), Vector3(2.2, 0.4, 2.2), Color(1, 0.85, 0.1), "Neon")
		koin.rotation_degrees = Vector3(90, randf_range(0, 360), 0)
	update_explorer()
	beri_tahu("Hujan koin")

func bunyi_nada(frekuensi):
	if not bunyi_player:
		bunyi_player = AudioStreamPlayer.new()
		add_child(bunyi_player)
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = 22050
	var data = PackedByteArray()
	var total = int(22050 * 0.22)
	for i in total:
		var nilai = sin(TAU * frekuensi * i / 22050.0) * 0.55 * (1.0 - float(i) / total)
		data.append(int(128 + nilai * 110))
	stream.data = data
	bunyi_player.stream = stream
	bunyi_player.play()

func suara_menang():
	for nada in [523, 659, 784, 1046]:
		bunyi_nada(nada)
		await get_tree().create_timer(0.16).timeout

func putar_musik():
	if not musik_player:
		musik_player = AudioStreamPlayer.new()
		add_child(musik_player)
		var stream = AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_8_BITS
		stream.mix_rate = 22050
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		var data = PackedByteArray()
		var total = 22050 * 4
		stream.loop_end = total
		for i in total:
			var t = float(i) / 22050.0
			var nilai = (sin(TAU * 261.6 * t) + sin(TAU * 329.6 * t) + sin(TAU * 392.0 * t)) / 3.0
			data.append(int(128 + nilai * 42))
		stream.data = data
		musik_player.stream = stream
		musik_player.volume_db = -14
	if musik_player.playing:
		musik_player.stop()
		beri_tahu("Musik mati")
	else:
		musik_player.play()
		beri_tahu("Musik nyala")

# ===== AKHIR BAGIAN 6 =====# ===== BAGIAN 7: SCRIPT EDITOR, LOADSTRING, REQUIRE, HTTP =====
var script_input: TextEdit
var script_log_label: Label
var module_input: LineEdit

func tampil_script():
	if not script_panel:
		script_box = panel_baru(Vector2(330, 65), Vector2(620, 575), "Script Editor")
		script_panel = script_box.get_parent().get_parent()
		script_input = TextEdit.new()
		script_input.custom_minimum_size = Vector2(570, 250)
		script_input.text = "print Halo dunia\npreset Rumah\nlangit sunset\nefek confetti"
		script_box.add_child(script_input)
		var baris = HBoxContainer.new()
		script_box.add_child(baris)
		tombol_baru(baris, "Jalankan", func(): jalankan_script_text(script_input.text))
		tombol_baru(baris, "Contoh", contoh_script)
		tombol_baru(baris, "Bersihkan Log", func(): script_log_label.text = "")
		tombol_baru(baris, "Tutup", func(): script_panel.visible = false)
		module_input = LineEdit.new()
		module_input.placeholder_text = "Nama module buat require, contoh: kota"
		script_box.add_child(module_input)
		tombol_baru(script_box, "Simpan Jadi Module", simpan_module)
		script_log_label = Label.new()
		script_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		script_log_label.text = "Log script di sini"
		script_box.add_child(script_log_label)
	script_panel.visible = true

func contoh_script():
	script_input.text = "print Bikin obby pelangi\ngenerator obby\nlangit siang\nefek pelangi\ntunggu 1\nprint Selesai bos"

func simpan_module():
	var nama = module_input.text.strip_edges()
	if nama == "":
		script_log("Isi nama module dulu")
		return
	DirAccess.make_dir_recursive_absolute("user://modules")
	var file = FileAccess.open("user://modules/" + nama + ".txt", FileAccess.WRITE)
	if file:
		file.store_string(script_input.text)
		file.close()
		script_log("Module tersimpan, pakai: require " + nama)
	else:
		script_log("Gagal simpan module")

func script_log(teks):
	if script_log_label:
		script_log_label.text += "\n" + str(teks)
	beri_tahu(str(teks))

func jalankan_script_text(teks):
	for baris in teks.split("\n"):
		await jalankan_baris(baris.strip_edges())
	script_log("Script selesai")

func ganti_variabel(teks):
	for kunci in script_vars.keys():
		teks = teks.replace("$" + str(kunci), str(script_vars[kunci]))
	return teks

func jalankan_baris(baris):
	baris = ganti_variabel(baris.strip_edges())
	if baris == "" or baris.begins_with("#") or baris.begins_with("--"):
		return
	var bagian = baris.split(" ", false)
	var perintah = bagian[0].to_lower()
	var sisa = baris.substr(perintah.length()).strip_edges()
	match perintah:
		"print":
			script_log(sisa)
		"spawn":
			if bagian.size() > 1:
				var bentuk = bagian[1].capitalize()
				var pos = Vector3(cam_focus.x, 3, cam_focus.z)
				if bagian.size() > 4:
					pos = Vector3(float(bagian[2]), float(bagian[3]), float(bagian[4]))
				var mi = bagian(bentuk, bentuk, pos, Vector3(4, 4, 4), Color(randf(), randf(), randf()), "Plastic")
				update_explorer()
				pilih_objek(mi)
		"preset":
			if bagian.size() > 1:
				spawn_preset(bagian[1].capitalize())
		"generator":
			match sisa.to_lower():
				"kota": buat_kota()
				"hutan": buat_hutan()
				"obby": buat_obby()
				"kastil": buat_kastil()
				"labirin": buat_labirin()
				"arena": buat_arena()
				_: script_log("Generator enggak dikenal: " + sisa)
		"warna":
			if selected:
				var daftar = {"merah": Color(1, 0.15, 0.15), "biru": Color(0.15, 0.4, 1), "hijau": Color(0.2, 0.85, 0.3), "kuning": Color(1, 0.9, 0.15), "ungu": Color(0.65, 0.25, 1), "pink": Color(1, 0.5, 0.8), "hitam": Color(0.05, 0.05, 0.05), "putih": Color(1, 1, 1), "oranye": Color(1, 0.55, 0.1)}
				selected.set_meta("warna", daftar.get(sisa.to_lower(), Color(randf(), randf(), randf())))
				terapkan_material(selected)
		"material":
			if selected and bagian.size() > 1:
				selected.set_meta("material", bagian[1].capitalize())
				terapkan_material(selected)
				tampil_properties()
		"geser":
			if selected and bagian.size() > 3:
				selected.position += Vector3(float(bagian[1]), float(bagian[2]), float(bagian[3]))
		"putar":
			putar_objek()
		"duplikat":
			duplikat_objek()
		"hapus":
			hapus_objek()
		"langit":
			var daftar2 = {"siang": Color(0.53, 0.75, 0.92), "sunset": Color(0.98, 0.55, 0.3), "malam": Color(0.03, 0.05, 0.15), "mendung": Color(0.55, 0.58, 0.62), "ungu": Color(0.45, 0.25, 0.7), "pink": Color(1, 0.65, 0.8)}
			atur_langit(daftar2.get(sisa.to_lower(), Color(0.53, 0.75, 0.92)), sisa)
		"efek":
			match sisa.to_lower():
				"hujan": efek_hujan()
				"salju": efek_salju()
				"confetti": efek_confetti()
				"bintang": efek_bintang()
				"pelangi": buat_pelangi()
				"awan": buat_awan()
				"matahari": buat_matahari()
				"bulan": buat_bulan()
				"kembangapi": kembang_api()
				"gempa": gempa()
				"asap": efek_asap()
				"gelembung": efek_gelembung()
				"daun": efek_daun()
				"koin": hujan_koin(20)
				_: script_log("Efek enggak dikenal: " + sisa)
		"tunggu":
			await get_tree().create_timer(clamp(float(sisa), 0.1, 10.0)).timeout
		"ulangi":
			if bagian.size() > 2:
				var jumlah = clamp(int(bagian[1]), 1, 50)
				var perintah_ulang = " ".join(bagian.slice(2))
				for i in jumlah:
					await jalankan_baris(perintah_ulang)
		"set":
			if bagian.size() > 2:
				script_vars[bagian[1]] = " ".join(bagian.slice(2))
		"tambah":
			if bagian.size() > 2:
				script_vars[bagian[1]] = float(script_vars.get(bagian[1], 0)) + float(bagian[2])
		"loadstring":
			await loadstring_jalankan(sisa)
		"loadstring_url":
			if bagian.size() > 1:
				await loadstring_url(bagian[1])
		"require":
			await require_module(sisa.trim_prefix("\"").trim_suffix("\"").trim_prefix("'").trim_suffix("'"))
		"http_get":
			if bagian.size() > 1:
				await http_get_script(bagian[1])
		"http_post":
			if bagian.size() > 2:
				await http_post_script(bagian[1], " ".join(bagian.slice(2)))
		"http_json":
			if bagian.size() > 1:
				await http_json_script(bagian[1])
		"musik":
			putar_musik()
		"bunyi":
			bunyi_nada(clamp(float(sisa), 60.0, 2000.0))
		"play":
			if not mode_play:
				toggle_play()
		_:
			script_log("Perintah enggak dikenal: " + perintah)

func loadstring_jalankan(kode):
	if not kontrol.get("loadstring", false):
		script_log("Loadstring mati, nyalakan di Settings dulu")
		return
	kode = kode.strip_edges().trim_prefix("\"").trim_suffix("\"").trim_prefix("'").trim_suffix("'")
	for baris in kode.split(";"):
		await jalankan_baris(baris.strip_edges())
	script_log("Loadstring selesai")

func loadstring_url(url):
	if not kontrol.get("loadstring", false):
		script_log("Loadstring mati, nyalakan di Settings dulu")
		return
	if not allow_http:
		script_log("Allow HTTP mati, nyalakan di Settings dulu")
		return
	var hasil = await http_kirim(url, HTTPClient.METHOD_GET)
	if hasil["kode"] != 200:
		script_log("Loadstring URL gagal, kode " + str(hasil["kode"]))
		return
	await jalankan_script_text(hasil["isi"])
	script_log("Loadstring URL selesai")

func http_kirim(url, metode, body = ""):
	if not allow_http:
		script_log("Allow HTTP mati, nyalakan di Settings dulu")
		return {"kode": 0, "isi": ""}
	var http = HTTPRequest.new()
	add_child(http)
	var err = http.request(url, ["Content-Type: application/json"], metode, body)
	if err != OK:
		http.queue_free()
		script_log("HTTP gagal mulai")
		return {"kode": 0, "isi": ""}
	var hasil = await http.request_completed
	var kode = hasil[1]
	var isi = hasil[3].get_string_from_utf8()
	http.queue_free()
	return {"kode": kode, "isi": isi}

func http_get_script(url):
	script_log("GET " + url)
	var hasil = await http_kirim(url, HTTPClient.METHOD_GET)
	script_vars["http_result"] = hasil["isi"]
	script_vars["http_code"] = hasil["kode"]
	script_log("Kode " + str(hasil["kode"]) + ": " + str(hasil["isi"]).left(300))

func http_post_script(url, body):
	script_log("POST " + url)
	var hasil = await http_kirim(url, HTTPClient.METHOD_POST, body)
	script_vars["http_result"] = hasil["isi"]
	script_vars["http_code"] = hasil["kode"]
	script_log("Kode " + str(hasil["kode"]) + ": " + str(hasil["isi"]).left(300))

func http_json_script(url):
	var hasil = await http_kirim(url, HTTPClient.METHOD_GET)
	var data = JSON.parse_string(hasil["isi"])
	if data is Dictionary:
		script_log("JSON diterima: " + ", ".join(data.keys()))
		for kunci in data.keys():
			if data[kunci] is float or data[kunci] is int or data[kunci] is String:
				script_vars[kunci] = data[kunci]
	else:
		script_log("Bukan JSON: " + str(hasil["isi"]).left(200))

func tes_http():
	allow_http = true
	await http_get_script("https://example.com")

# ===== AKHIR BAGIAN 7 =====# ===== BAGIAN 8: SAVE, LOAD, EXPORT ROBLOX =====
var place_input: LineEdit
var export_input: TextEdit
var export_list: VBoxContainer

func tampil_export():
	if not export_panel:
		var box = panel_baru(Vector2(340, 65), Vector2(600, 575), "Save, Load, Export")
		export_panel = box.get_parent().get_parent()
		place_input = LineEdit.new()
		place_input.placeholder_text = "Nama place, contoh: kota_ku"
		place_input.text = "place_ku"
		box.add_child(place_input)
		var baris = HBoxContainer.new()
		box.add_child(baris)
		tombol_baru(baris, "Simpan Place", func(): simpan_place(place_input.text.strip_edges()))
		tombol_baru(baris, "Muat Place", func(): muat_place(place_input.text.strip_edges()))
		tombol_baru(baris, "Export Luau", export_roblox)
		tombol_baru(baris, "Salin Kode", func():
			DisplayServer.clipboard_set(export_input.text)
			beri_tahu("Kode Luau tersalin"))
		tombol_baru(baris, "Tutup", func(): export_panel.visible = false)
		var label = Label.new()
		label.text = "Place tersimpan, klik buat muat:"
		box.add_child(label)
		export_list = VBoxContainer.new()
		box.add_child(export_list)
		export_input = TextEdit.new()
		export_input.custom_minimum_size = Vector2(550, 230)
		export_input.placeholder_text = "Hasil export Luau muncul di sini"
		box.add_child(export_input)
	segarkan_daftar_place()
	export_panel.visible = true

func segarkan_daftar_place():
	if not export_list:
		return
	for anak in export_list.get_children():
		anak.queue_free()
	DirAccess.make_dir_recursive_absolute("user://places")
	var dir = DirAccess.open("user://places")
	if not dir:
		return
	for file in dir.get_files():
		if file.ends_with(".json"):
			var nama = file.trim_suffix(".json")
			tombol_baru(export_list, nama, func():
				place_input.text = nama
				muat_place(nama))

func data_place():
	var daftar = []
	for item in snapshot():
		daftar.append({
			"name": item["name"],
			"shape": item["shape"],
			"pos": [item["pos"].x, item["pos"].y, item["pos"].z],
			"rot": [item["rot"].x, item["rot"].y, item["rot"].z],
			"size": [item["size"].x, item["size"].y, item["size"].z],
			"warna": [item["warna"].r, item["warna"].g, item["warna"].b],
			"material": item["material"],
			"anchored": item["anchored"],
			"transparency": item["transparency"]
		})
	return {
		"objects": daftar,
		"langit": [env_ref.background_color.r, env_ref.background_color.g, env_ref.background_color.b],
		"walkspeed": kontrol["walkspeed"],
		"jumppower": kontrol["jumppower"],
		"gravity": kontrol["gravity"],
		"allow_http": allow_http,
		"loadstring": kontrol["loadstring"],
		"script": script_input.text if script_input else ""
	}

func simpan_place(nama):
	if nama == "":
		beri_tahu("Isi nama place dulu")
		return
	DirAccess.make_dir_recursive_absolute("user://places")
	var file = FileAccess.open("user://places/" + nama + ".json", FileAccess.WRITE)
	if not file:
		beri_tahu("Gagal simpan place")
		return
	file.store_string(JSON.stringify(data_place()))
	file.close()
	segarkan_daftar_place()
	suara_menang()
	beri_tahu("Place " + nama + " tersimpan")

func muat_place(nama):
	var path = "user://places/" + nama + ".json"
	if not FileAccess.file_exists(path):
		beri_tahu("Place " + nama + " enggak ada")
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (data is Dictionary):
		beri_tahu("File place rusak")
		return
	catat_undo()
	var daftar = []
	for item in data.get("objects", []):
		daftar.append({
			"name": item["name"],
			"shape": item["shape"],
			"pos": Vector3(item["pos"][0], item["pos"][1], item["pos"][2]),
			"rot": Vector3(item["rot"][0], item["rot"][1], item["rot"][2]),
			"size": Vector3(item["size"][0], item["size"][1], item["size"][2]),
			"warna": Color(item["warna"][0], item["warna"][1], item["warna"][2]),
			"material": item["material"],
			"anchored": item["anchored"],
			"transparency": item["transparency"]
		})
	pulihkan(daftar)
	var langit = data.get("langit", [0.53, 0.75, 0.92])
	env_ref.background_color = Color(langit[0], langit[1], langit[2])
	kontrol["walkspeed"] = float(data.get("walkspeed", 16))
	kontrol["jumppower"] = float(data.get("jumppower", 28))
	kontrol["gravity"] = float(data.get("gravity", 30))
	allow_http = bool(data.get("allow_http", false))
	kontrol["loadstring"] = bool(data.get("loadstring", false))
	if script_input and str(data.get("script", "")) != "":
		script_input.text = str(data["script"])
	beri_tahu("Place " + nama + " dimuat")

func export_roblox():
	var baris = []
	baris.append("-- Export dari Studio HP Indonesia")
	baris.append("-- Tempel di Roblox Studio Command Bar atau Script, lalu Run")
	baris.append("local HttpService = game:GetService(\"HttpService\")")
	baris.append("-- HttpServiceEnabled: " + str(allow_http).to_lower() + " (nyalakan manual di Game Settings > Security)")
	baris.append("game.Lighting.ClockTime = " + str(waktu_hari))
	for obj in objects:
		if not is_instance_valid(obj):
			continue
		var ukuran = obj.get_aabb().size * obj.scale
		var warna = obj.get_meta("warna", Color(1, 0, 0))
		var bentuk = str(obj.get_meta("shape", "Part"))
		var kelas = "Part"
		if bentuk == "Wedge":
			kelas = "WedgePart"
		baris.append("local p = Instance.new(\"" + kelas + "\")")
		baris.append("p.Name = \"" + obj.name + "\"")
		if bentuk == "Bola":
			baris.append("p.Shape = Enum.PartType.Ball")
		elif bentuk == "Silinder":
			baris.append("p.Shape = Enum.PartType.Cylinder")
		baris.append("p.Size = Vector3.new(" + str(snapped(ukuran.x, 0.01)) + ", " + str(snapped(ukuran.y, 0.01)) + ", " + str(snapped(ukuran.z, 0.01)) + ")")
		baris.append("p.Position = Vector3.new(" + str(snapped(obj.position.x, 0.01)) + ", " + str(snapped(obj.position.y, 0.01)) + ", " + str(snapped(obj.position.z, 0.01)) + ")")
		baris.append("p.Orientation = Vector3.new(" + str(snapped(obj.rotation_degrees.x, 0.01)) + ", " + str(snapped(obj.rotation_degrees.y, 0.01)) + ", " + str(snapped(obj.rotation_degrees.z, 0.01)) + ")")
		baris.append("p.Color = Color3.fromRGB(" + str(int(warna.r * 255)) + ", " + str(int(warna.g * 255)) + ", " + str(int(warna.b * 255)) + ")")
		baris.append("p.Material = Enum.Material." + str(obj.get_meta("material", "Plastic")))
		baris.append("p.Anchored = " + str(bool(obj.get_meta("anchored", true))).to_lower())
		baris.append("p.Transparency = " + str(float(obj.get_meta("transparency", 0.0))))
		baris.append("p.CanCollide = " + str(bool(obj.get_meta("cancollide", true))).to_lower())
		baris.append("p.Parent = workspace")
	export_input.text = "\n".join(baris)
	var file = FileAccess.open("user://export_roblox.lua", FileAccess.WRITE)
	if file:
		file.store_string(export_input.text)
		file.close()
	beri_tahu("Export Luau jadi, " + str(objects.size()) + " objek")

# ===== AKHIR BAGIAN 8 =====# ===== BAGIAN 9: LOGIN, PROFIL, PUBLISH ROBLOX =====
var profil_input: LineEdit
var profil_label: Label
var profil_avatar: TextureRect
var publish_label: Label

func tampil_profil():
	if not profil_panel:
		var box = panel_baru(Vector2(440, 80), Vector2(400, 540), "Login Roblox")
		profil_panel = box.get_parent().get_parent()
		var info = Label.new()
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.text = "Masukkan username Roblox kamu. Tanpa password, password jangan pernah dikasih ke aplikasi mana pun."
		box.add_child(info)
		profil_input = LineEdit.new()
		profil_input.placeholder_text = "Username Roblox"
		box.add_child(profil_input)
		tombol_baru(box, "Login / Cek Profil", cek_profil_roblox)
		profil_avatar = TextureRect.new()
		profil_avatar.custom_minimum_size = Vector2(160, 160)
		profil_avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		profil_avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		box.add_child(profil_avatar)
		profil_label = Label.new()
		profil_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		profil_label.text = "Belum login"
		box.add_child(profil_label)
		tombol_baru(box, "Publish ke Roblox", tampil_publish_roblox)
		tombol_baru(box, "Tutup", func(): profil_panel.visible = false)
		var cfg = ConfigFile.new()
		if cfg.load("user://profil.cfg") == OK:
			profil_input.text = str(cfg.get_value("profil", "username", ""))
			if profil_input.text != "":
				profil_label.text = "Login sebagai " + profil_input.text
	profil_panel.visible = true

func cek_profil_roblox():
	var username = profil_input.text.strip_edges()
	if username == "":
		profil_label.text = "Isi username dulu bro"
		return
	allow_http = true
	profil_label.text = "Mencari " + username + "..."
	var hasil = await http_kirim("https://users.roblox.com/v1/usernames/users", HTTPClient.METHOD_POST, JSON.stringify({"usernames": [username], "excludeBannedUsers": true}))
	var data = JSON.parse_string(hasil["isi"])
	if not (data is Dictionary) or data.get("data", []).is_empty():
		profil_label.text = "Username enggak ketemu, cek ejaannya"
		return
	var user = data["data"][0]
	var id = int(user["id"])
	var cfg = ConfigFile.new()
	cfg.set_value("profil", "username", str(user["name"]))
	cfg.set_value("profil", "id", id)
	cfg.save("user://profil.cfg")
	profil_label.text = "Login sebagai " + str(user["displayName"]) + " (@" + str(user["name"]) + ")\nID: " + str(id)
	suara_menang()
	var hasil2 = await http_kirim("https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds=" + str(id) + "&size=150x150&format=Png&isCircular=false", HTTPClient.METHOD_GET)
	var data2 = JSON.parse_string(hasil2["isi"])
	if data2 is Dictionary and not data2.get("data", []).is_empty():
		var url_gambar = str(data2["data"][0].get("imageUrl", ""))
		if url_gambar != "":
			var http = HTTPRequest.new()
			add_child(http)
			if http.request(url_gambar) == OK:
				var jawaban = await http.request_completed
				var gambar = Image.new()
				if gambar.load_png_from_buffer(jawaban[3]) == OK:
					profil_avatar.texture = ImageTexture.create_from_image(gambar)
			http.queue_free()

func tampil_publish_roblox():
	if not publish_panel:
		var box = panel_baru(Vector2(390, 80), Vector2(500, 540), "Publish ke Akun Roblox")
		publish_panel = box.get_parent().get_parent()
		publish_label = Label.new()
		publish_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		publish_label.text = "Cara publish yang aman:\n1. Klik Export Luau di bawah\n2. Klik Salin Kode\n3. Buka Creator Hub, buat experience baru\n4. Buka place-nya di Roblox Studio\n5. Tempel kode di Command Bar, tekan Enter\n6. File > Publish to Roblox\n\nAplikasi ini enggak minta password atau cookie kamu. Publish langsung dari HP butuh izin resmi Roblox, itu target kita berikutnya."
		box.add_child(publish_label)
		tombol_baru(box, "Export Luau Sekarang", func():
			tampil_export()
			export_roblox())
		tombol_baru(box, "Buka Creator Hub", func(): OS.shell_open("https://create.roblox.com/dashboard/creations"))
		tombol_baru(box, "Tutup", func(): publish_panel.visible = false)
	publish_panel.visible = true

# ===== AKHIR BAGIAN 9 =====# ===== BAGIAN 10: AI BUILDER API =====
var ai_input: LineEdit
var ai_label: Label
var ai_key_input: LineEdit
var ai_model_input: LineEdit
var ai_http: HTTPRequest
var ai_provider = "gemini"

func tampil_ai():
	if not ai_panel:
		var box = panel_baru(Vector2(390, 65), Vector2(500, 590), "AI Builder API")
		ai_panel = box.get_parent().get_parent()
		var info = Label.new()
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.text = "Ketik mau bikin apa. AI beneran yang mikir, app yang bangun. API Key cuma disimpan di HP ini, jangan kasih ke siapa pun."
		box.add_child(info)
		ai_key_input = LineEdit.new()
		ai_key_input.placeholder_text = "API Key AI kamu"
		ai_key_input.secret = true
		box.add_child(ai_key_input)
		ai_model_input = LineEdit.new()
		ai_model_input.text = "gemini-2.5-flash"
		ai_model_input.placeholder_text = "Nama model"
		box.add_child(ai_model_input)
		var baris = HBoxContainer.new()
		box.add_child(baris)
		tombol_baru(baris, "Pakai Gemini", func():
			ai_provider = "gemini"
			ai_model_input.text = "gemini-2.5-flash"
			ai_label.text = "Provider: Gemini")
		tombol_baru(baris, "Pakai OpenAI", func():
			ai_provider = "openai"
			ai_model_input.text = "gpt-4o-mini"
			ai_label.text = "Provider: OpenAI")
		tombol_baru(box, "Simpan API Key di HP", simpan_ai_key)
		ai_input = LineEdit.new()
		ai_input.placeholder_text = "buatkan kota malam ada portal dan hujan"
		box.add_child(ai_input)
		tombol_baru(box, "Buatkan Pakai AI", ai_buat)
		tombol_baru(box, "Buatkan Tanpa API (Lokal)", ai_buat_lokal)
		ai_label = Label.new()
		ai_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ai_label.text = "Provider: Gemini"
		box.add_child(ai_label)
		tombol_baru(box, "Contoh: Kota malam portal hujan", func(): ai_input.text = "buatkan kota malam ada portal, lampu, dan hujan")
		tombol_baru(box, "Contoh: Kastil sunset robot", func(): ai_input.text = "buatkan kastil sunset ada menara, api, dan robot penjaga")
		tombol_baru(box, "Contoh: Obby pelangi", func(): ai_input.text = "buatkan obby pelangi ada koin dan checkpoint")
		tombol_baru(box, "Tutup", func(): ai_panel.visible = false)
		muat_ai_key()
	ai_panel.visible = true

func simpan_ai_key():
	var cfg = ConfigFile.new()
	cfg.set_value("ai", "key", ai_key_input.text.strip_edges())
	cfg.set_value("ai", "model", ai_model_input.text.strip_edges())
	cfg.set_value("ai", "provider", ai_provider)
	cfg.save("user://ai.cfg")
	ai_label.text = "API Key tersimpan di HP ini saja"

func muat_ai_key():
	var cfg = ConfigFile.new()
	if cfg.load("user://ai.cfg") == OK:
		ai_key_input.text = str(cfg.get_value("ai", "key", ""))
		ai_model_input.text = str(cfg.get_value("ai", "model", "gemini-2.5-flash"))
		ai_provider = str(cfg.get_value("ai", "provider", "gemini"))
		ai_label.text = "Provider: " + ai_provider

func ai_prompt(perintah):
	return "Kamu adalah AI Builder untuk game studio anak di HP. Pengguna minta: \"" + perintah + "\". Balas HANYA JSON valid tanpa markdown, bentuknya {\"actions\":[{\"type\":\"generator\",\"name\":\"kota\"},{\"type\":\"preset\",\"name\":\"Portal\",\"count\":1},{\"type\":\"sky\",\"name\":\"malam\"},{\"type\":\"effect\",\"name\":\"hujan\"},{\"type\":\"spawn\",\"name\":\"Menara\",\"shape\":\"Part\",\"pos\":[0,5,0],\"size\":[4,10,4],\"color\":[1,0,0],\"material\":\"Neon\"}]}. Type yang boleh: generator dengan name kota, hutan, obby, kastil, labirin, arena. preset dengan name Rumah, Mobil, Pohon, Menara, Jembatan, Tangga, Koin, Checkpoint, Portal, Api, Air, Gunung, Lampu, Dummy, Robot. sky dengan name siang, sunset, malam, mendung, ungu, pink. effect dengan name hujan, salju, confetti, bintang, pelangi, awan, matahari, bulan, kembangapi, gempa, asap, gelembung, daun. spawn bebas untuk bentuk tambahan, shape Part, Bola, Silinder, atau Wedge, material Plastic, Wood, Metal, Glass, Neon, Brick, Concrete, Grass, Marble, Sand. Maksimal 25 actions. Buat yang seru dan sesuai permintaan."

func ai_buat():
	var perintah = ai_input.text.strip_edges()
	var key = ai_key_input.text.strip_edges()
	if perintah == "":
		ai_label.text = "Ketik dulu mau bikin apa bro"
		return
	if key == "":
		ai_label.text = "Isi API Key dulu, atau pakai tombol Tanpa API"
		return
	allow_http = true
	simpan_ai_key()
	ai_label.text = "AI lagi mikir..."
	if not ai_http:
		ai_http = HTTPRequest.new()
		add_child(ai_http)
		ai_http.request_completed.connect(_ai_selesai)
	var model = ai_model_input.text.strip_edges()
	var err = OK
	if ai_provider == "openai":
		var body = JSON.stringify({"model": model, "temperature": 0.7, "messages": [{"role": "user", "content": ai_prompt(perintah)}]})
		err = ai_http.request("https://api.openai.com/v1/chat/completions", ["Content-Type: application/json", "Authorization: Bearer " + key], HTTPClient.METHOD_POST, body)
	else:
		var body2 = JSON.stringify({"contents": [{"parts": [{"text": ai_prompt(perintah)}]}], "generationConfig": {"temperature": 0.7, "responseMimeType": "application/json"}})
		var url = "https://generativelanguage.googleapis.com/v1beta/models/" + model + ":generateContent"
		err = ai_http.request(url, ["Content-Type: application/json", "x-goog-api-key: " + key], HTTPClient.METHOD_POST, body2)
	if err != OK:
		ai_label.text = "Gagal mulai, cek internet"

func _ai_selesai(hasil, kode, header, body):
	var teks = body.get_string_from_utf8()
	var data = JSON.parse_string(teks)
	if kode != 200 or not (data is Dictionary):
		ai_label.text = "API AI gagal, kode " + str(kode) + ": " + teks.left(300)
		return
	var isi = ""
	if ai_provider == "openai":
		var pilihan = data.get("choices", [])
		if not pilihan.is_empty():
			isi = str(pilihan[0].get("message", {}).get("content", ""))
	else:
		var kandidat = data.get("candidates", [])
		if not kandidat.is_empty():
			var bagian_ai = kandidat[0].get("content", {}).get("parts", [])
			if not bagian_ai.is_empty():
				isi = str(bagian_ai[0].get("text", ""))
	isi = isi.replace("```json", "").replace("```", "").strip_edges()
	var rencana = JSON.parse_string(isi)
	if not (rencana is Dictionary) or not rencana.has("actions"):
		ai_label.text = "AI jawab tapi formatnya salah: " + isi.left(300)
		return
	ai_eksekusi(rencana["actions"])

func ai_eksekusi(actions):
	catat_undo()
	var dibuat = []
	for aksi in actions.slice(0, 25):
		if not (aksi is Dictionary):
			continue
		var tipe = str(aksi.get("type", ""))
		var nama = str(aksi.get("name", ""))
		var jumlah = clamp(int(aksi.get("count", 1)), 1, 10)
		match tipe:
			"generator":
				match nama:
					"kota": buat_kota()
					"hutan": buat_hutan()
					"obby": buat_obby()
					"kastil": buat_kastil()
					"labirin": buat_labirin()
					"arena": buat_arena()
				dibuat.append(nama)
			"preset":
				for i in jumlah:
					spawn_preset(nama)
				dibuat.append(str(jumlah) + " " + nama)
			"sky":
				var warna = {"siang": Color(0.53, 0.75, 0.92), "sunset": Color(0.98, 0.55, 0.3), "malam": Color(0.03, 0.05, 0.15), "mendung": Color(0.55, 0.58, 0.62), "ungu": Color(0.45, 0.25, 0.7), "pink": Color(1, 0.65, 0.8)}
				atur_langit(warna.get(nama, Color(0.53, 0.75, 0.92)), nama)
				dibuat.append("langit " + nama)
			"effect":
				match nama:
					"hujan": efek_hujan()
					"salju": efek_salju()
					"confetti": efek_confetti()
					"bintang": efek_bintang()
					"pelangi": buat_pelangi()
					"awan": buat_awan()
					"matahari": buat_matahari()
					"bulan": buat_bulan()
					"kembangapi": kembang_api()
					"gempa": gempa()
					"asap": efek_asap()
					"gelembung": efek_gelembung()
					"daun": efek_daun()
				dibuat.append(nama)
			"spawn":
				var pos = aksi.get("pos", [0, 3, 0])
				var ukuran = aksi.get("size", [4, 4, 4])
				var warna2 = aksi.get("color", [1, 0, 0])
				var bentuk = str(aksi.get("shape", "Part"))
				if bentuk not in ["Part", "Bola", "Silinder", "Wedge"]:
					bentuk = "Part"
				var mi = bagian(nama if nama != "" else "AI", bentuk, Vector3(clamp(float(pos[0]), -60, 60), clamp(float(pos[1]), 0, 60), clamp(float(pos[2]), -60, 60)), Vector3(clamp(float(ukuran[0]), 0.5, 40), clamp(float(ukuran[1]), 0.5, 40), clamp(float(ukuran[2]), 0.5, 40)), Color(clamp(float(warna2[0]), 0, 1), clamp(float(warna2[1]), 0, 1), clamp(float(warna2[2]), 0, 1)), str(aksi.get("material", "Plastic")))
				dibuat.append(mi.name)
	ai_label.text = "AI selesai bangun: " + ", ".join(dibuat)
	beri_tahu("AI Builder selesai")
	suara_menang()
	update_explorer()

func ai_buat_lokal():
	var teks = ai_input.text.to_lower().strip_edges()
	if teks == "":
		ai_label.text = "Ketik dulu mau bikin apa bro"
		return
	var jumlah = 1
	for kata in teks.split(" ", false):
		if kata.is_valid_int():
			jumlah = clamp(int(kata), 1, 10)
	var dibuat = []
	if teks.contains("malam"):
		atur_langit(Color(0.03, 0.05, 0.15), "Malam")
		dibuat.append("langit malam")
	elif teks.contains("sunset"):
		atur_langit(Color(0.98, 0.55, 0.3), "Sunset")
		dibuat.append("langit sunset")
	if teks.contains("obby"):
		buat_obby()
		dibuat.append("obby")
	if teks.contains("kota"):
		buat_kota()
		dibuat.append("kota")
	if teks.contains("hutan"):
		buat_hutan()
		dibuat.append("hutan")
	if teks.contains("kastil"):
		buat_kastil()
		dibuat.append("kastil")
	if teks.contains("labirin"):
		buat_labirin()
		dibuat.append("labirin")
	if teks.contains("arena"):
		buat_arena()
		dibuat.append("arena")
	var preset = {"rumah": "Rumah", "mobil": "Mobil", "pohon": "Pohon", "menara": "Menara", "portal": "Portal", "lampu": "Lampu", "robot": "Robot", "api": "Api"}
	for kunci in preset.keys():
		if teks.contains(kunci):
			for i in jumlah:
				spawn_preset(preset[kunci])
			dibuat.append(kunci)
	if teks.contains("pelangi"):
		buat_pelangi()
		dibuat.append("pelangi")
	if teks.contains("hujan"):
		efek_hujan()
		dibuat.append("hujan")
	ai_label.text = "Selesai: " + ", ".join(dibuat) if not dibuat.is_empty() else "Aku belum paham, coba pakai API AI"
	update_explorer()

# ===== AKHIR BAGIAN 10 =====# ===== BAGIAN 11: SETTINGS POJOK =====
func slider_baru(parent, teks, minv, maxv, nilai, fungsi):
	var box = VBoxContainer.new()
	var label = Label.new()
	label.text = teks
	box.add_child(label)
	var slider = HSlider.new()
	slider.min_value = minv
	slider.max_value = maxv
	slider.value = nilai
	slider.step = 0.01
	slider.custom_minimum_size.x = 220
	slider.value_changed.connect(fungsi)
	box.add_child(slider)
	parent.add_child(box)
	return slider

func centang_settings(parent, teks, nilai, fungsi):
	var centang = CheckBox.new()
	centang.text = teks
	centang.button_pressed = nilai
	centang.toggled.connect(fungsi)
	parent.add_child(centang)
	return centang

func judul_settings(teks):
	var label = Label.new()
	label.text = "== " + teks + " =="
	settings_box.add_child(label)

func buat_settings():
	settings_box = panel_baru(Vector2(995, 55), Vector2(275, 530), "Settings")
	settings_panel = settings_box.get_parent().get_parent()
	tombol_baru(settings_box, "Tutup Settings", toggle_settings)
	judul_settings("Lighting")
	slider_baru(settings_box, "Sun Brightness", 0, 3, 1, func(v): sun_ref.light_energy = v)
	slider_baru(settings_box, "Ambient", 0, 2, 0.7, func(v): env_ref.ambient_light_energy = v)
	slider_baru(settings_box, "Clock Time", 0, 24, 12, func(v):
		waktu_hari = v
		sun_ref.rotation_degrees.x = -180.0 + v * 7.5)
	slider_baru(settings_box, "Sun Angle", -180, 180, -30, func(v): sun_ref.rotation_degrees.y = v)
	centang_settings(settings_box, "Shadows", true, func(on): sun_ref.shadow_enabled = on)
	centang_settings(settings_box, "Fog", false, func(on): env_ref.fog_enabled = on)
	slider_baru(settings_box, "Fog Density", 0, 0.05, 0.01, func(v): env_ref.fog_density = v)
	centang_settings(settings_box, "Bloom / Glow", false, func(on): env_ref.glow_enabled = on)
	slider_baru(settings_box, "Saturation", 0, 2, 1, func(v):
		env_ref.adjustment_enabled = true
		env_ref.adjustment_saturation = v)
	slider_baru(settings_box, "Contrast", 0, 2, 1, func(v):
		env_ref.adjustment_enabled = true
		env_ref.adjustment_contrast = v)
	slider_baru(settings_box, "Brightness", 0, 2, 1, func(v):
		env_ref.adjustment_enabled = true
		env_ref.adjustment_brightness = v)
	judul_settings("Langit")
	tombol_baru(settings_box, "Sky Siang", func(): atur_langit(Color(0.53, 0.75, 0.92), "Siang"))
	tombol_baru(settings_box, "Sky Sunset", func(): atur_langit(Color(0.98, 0.55, 0.3), "Sunset"))
	tombol_baru(settings_box, "Sky Malam", func(): atur_langit(Color(0.03, 0.05, 0.15), "Malam"))
	tombol_baru(settings_box, "Sky Mendung", func(): atur_langit(Color(0.55, 0.58, 0.62), "Mendung"))
	tombol_baru(settings_box, "Sky Ungu", func(): atur_langit(Color(0.45, 0.25, 0.7), "Ungu"))
	tombol_baru(settings_box, "Sky Pink", func(): atur_langit(Color(1, 0.65, 0.8), "Pink"))
	tombol_baru(settings_box, "Siklus Siang Malam", toggle_siklus_hari)
	tombol_baru(settings_box, "Hujan Terus", toggle_hujan)
	tombol_baru(settings_box, "Salju Terus", toggle_salju)
	judul_settings("Pemain")
	slider_baru(settings_box, "Walk Speed", 4, 60, 16, func(v): kontrol["walkspeed"] = v)
	slider_baru(settings_box, "Jump Power", 5, 80, 28, func(v): kontrol["jumppower"] = v)
	slider_baru(settings_box, "Gravity", 0, 60, 30, func(v): kontrol["gravity"] = v)
	slider_baru(settings_box, "Camera FOV", 40, 110, 75, func(v): camera.fov = v)
	judul_settings("Editor")
	slider_baru(settings_box, "Grid Snap", 0.25, 5, 1, func(v): grid_snap = v)
	slider_baru(settings_box, "Rotate Snap", 1, 90, 15, func(v): rotate_snap = v)
	slider_baru(settings_box, "Baseplate Size", 32, 256, 64, func(v):
		for obj in objects:
			if obj.name == "Baseplate":
				obj.scale = Vector3(v / 64.0, 1, v / 64.0))
	tombol_baru(settings_box, "Baseplate Hijau", func(): ganti_baseplate(Color(0.25, 0.65, 0.25)))
	tombol_baru(settings_box, "Baseplate Pasir", func(): ganti_baseplate(Color(0.85, 0.75, 0.5)))
	tombol_baru(settings_box, "Baseplate Abu", func(): ganti_baseplate(Color(0.45, 0.45, 0.45)))
	tombol_baru(settings_box, "Baseplate Salju", func(): ganti_baseplate(Color(0.95, 0.97, 1)))
	judul_settings("Security")
	centang_settings(settings_box, "Allow HTTP", allow_http, func(on): allow_http = on)
	centang_settings(settings_box, "Loadstring Enabled", bool(kontrol["loadstring"]), func(on): kontrol["loadstring"] = on)
	tombol_baru(settings_box, "Tes HTTP", tes_http)
	judul_settings("Online dan AI")
	tombol_baru(settings_box, "AI Builder", tampil_ai)
	tombol_baru(settings_box, "Login / Profil Roblox", tampil_profil)
	tombol_baru(settings_box, "Save / Export Roblox", tampil_export)
	tombol_baru(settings_box, "Publish ke Roblox", tampil_publish_roblox)
	judul_settings("Suara")
	tombol_baru(settings_box, "Musik On/Off", putar_musik)
	tombol_baru(settings_box, "Tes Suara", func(): bunyi_nada(660))
	tombol_baru(settings_box, "Tutup Settings", toggle_settings)

func toggle_settings():
	if not settings_panel:
		buat_settings()
	settings_panel.visible = not settings_panel.visible
	if settings_panel.visible:
		explorer_panel.visible = false
		properties_panel.visible = false
		if terrain_panel:
			terrain_panel.visible = false
		if script_panel:
			script_panel.visible = false
		if fitur_panel:
			fitur_panel.visible = false
		if ai_panel:
			ai_panel.visible = false
		if profil_panel:
			profil_panel.visible = false

# ===== AKHIR BAGIAN 11 =====# ===== BAGIAN 12: MENU FITUR =====
func judul_fitur(teks):
	var label = Label.new()
	label.text = "== " + teks + " =="
	fitur_box.add_child(label)

func toggle_fitur():
	if not fitur_panel:
		fitur_box = panel_baru(Vector2(8, 55), Vector2(215, 600), "Fitur")
		fitur_panel = fitur_box.get_parent().get_parent()
		tombol_baru(fitur_box, "Tutup Fitur", toggle_fitur)
		judul_fitur("Part")
		tombol_baru(fitur_box, "Part Kotak", func(): spawn_part("Part"))
		tombol_baru(fitur_box, "Bola", func(): spawn_part("Bola"))
		tombol_baru(fitur_box, "Silinder", func(): spawn_part("Silinder"))
		tombol_baru(fitur_box, "Wedge", func(): spawn_part("Wedge"))
		judul_fitur("Preset")
		for nama in ["Rumah", "Mobil", "Pohon", "Menara", "Jembatan", "Tangga", "Koin", "Checkpoint", "Portal", "Api", "Air", "Gunung", "Lampu", "Dummy", "Robot"]:
			var n = nama
			tombol_baru(fitur_box, n, func(): spawn_preset(n))
		judul_fitur("Generator")
		tombol_baru(fitur_box, "Buat Kota", buat_kota)
		tombol_baru(fitur_box, "Buat Hutan", buat_hutan)
		tombol_baru(fitur_box, "Buat Obby", buat_obby)
		tombol_baru(fitur_box, "Buat Kastil", buat_kastil)
		tombol_baru(fitur_box, "Buat Labirin", buat_labirin)
		tombol_baru(fitur_box, "Buat Arena", buat_arena)
		judul_fitur("Efek")
		tombol_baru(fitur_box, "Hujan", efek_hujan)
		tombol_baru(fitur_box, "Salju", efek_salju)
		tombol_baru(fitur_box, "Confetti", efek_confetti)
		tombol_baru(fitur_box, "Pelangi", buat_pelangi)
		tombol_baru(fitur_box, "Awan", buat_awan)
		tombol_baru(fitur_box, "Bintang", efek_bintang)
		tombol_baru(fitur_box, "Matahari", buat_matahari)
		tombol_baru(fitur_box, "Bulan", buat_bulan)
		tombol_baru(fitur_box, "Kembang Api", kembang_api)
		tombol_baru(fitur_box, "Gempa", gempa)
		tombol_baru(fitur_box, "Hujan Koin", func(): hujan_koin(20))
		tombol_baru(fitur_box, "Musik On/Off", putar_musik)
		judul_fitur("Editor")
		tombol_baru(fitur_box, "Tool Edit", tampil_tool)
		tombol_baru(fitur_box, "Terrain", tampil_terrain)
		tombol_baru(fitur_box, "Undo", undo)
		tombol_baru(fitur_box, "Redo", redo)
		tombol_baru(fitur_box, "Hapus Semua", hapus_semua)
		judul_fitur("Online")
		tombol_baru(fitur_box, "AI Builder", tampil_ai)
		tombol_baru(fitur_box, "Script Editor", tampil_script)
		tombol_baru(fitur_box, "Login Roblox", tampil_profil)
		tombol_baru(fitur_box, "Save / Export", tampil_export)
		tombol_baru(fitur_box, "Publish Roblox", tampil_publish_roblox)
		tombol_baru(fitur_box, "Tutup Fitur", toggle_fitur)
	fitur_panel.visible = not fitur_panel.visible

# ===== AKHIR BAGIAN 12 =====
# ===== SELESAI, STUDIO HP INDONESIA =====
func pasang_foto_menu():
	var foto = TextureRect.new()
	foto.texture = load("res://V4hatwybcarvwtbakyqbw5q5v5vq5vw5w.jpg")
	foto.position = Vector2(590, 60)
	foto.size = Vector2(100, 100)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	menu_panel.add_child(foto)
