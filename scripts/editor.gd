extends Control

var viewport_container: SubViewportContainer
var world: Node3D
var camera_pivot: Node3D
var camera: Camera3D
var objects: Array = []
var selected: MeshInstance3D = null
var jumlah = {"Part": 0, "Bola": 0, "Spawn": 0}
var yaw = 0.6
var pitch = -0.6
var jarak_kamera = 35.0
var dragging = false
var mode_play = false
var player: CharacterBody3D
var arah_jalan = Vector3.ZERO
var warna_list = [Color.RED, Color.BLUE, Color.GREEN, Color.YELLOW, Color.ORANGE, Color.PURPLE, Color.CYAN, Color(1, 0.4, 0.7)]
var warna_index = 0

func _ready():
    $Kembali.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Home.tscn"))
    $Play.pressed.connect(mulai_play)
    $Stop.pressed.connect(stop_play)
    $Save.pressed.connect(simpan)
    $TambahPart.pressed.connect(func(): tambah_objek("Part"))
    $TambahBola.pressed.connect(func(): tambah_objek("Bola"))
    $TambahSpawn.pressed.connect(func(): tambah_objek("Spawn"))
    buat_viewport_3d()
    buat_tombol_editor()
    buat_tombol_play()
    muat_simpanan()
    update_explorer()
    $ViewportLabel.text = ""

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
    viewport_container.add_child(sub)
    world = Node3D.new()
    sub.add_child(world)
    var env = WorldEnvironment.new()
    var e = Environment.new()
    e.background_mode = Environment.BG_COLOR
    e.background_color = Color(0.53, 0.75, 0.92)
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color.WHITE
    e.ambient_light_energy = 0.7
    env.environment = e
    world.add_child(env)
    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-50, -30, 0)
    sun.shadow_enabled = true
    world.add_child(sun)
    camera_pivot = Node3D.new()
    world.add_child(camera_pivot)
    camera = Camera3D.new()
    camera_pivot.add_child(camera)
    update_kamera()
    buat_kotak("Baseplate", Vector3(0, -0.5, 0), Vector3(64, 1, 64), Color(0.45, 0.45, 0.45), false)
    buat_kotak("SpawnLocation", Vector3(0, 0.25, 0), Vector3(6, 0.5, 6), Color(0.2, 0.8, 0.3), false)
    viewport_container.gui_input.connect(_on_viewport_input)

func buat_kotak(nama, pos, ukuran, warna, bisa_dipilih):
    var mi = MeshInstance3D.new()
    mi.name = nama
    var mesh = BoxMesh.new()
    mesh.size = ukuran
    mi.mesh = mesh
    mi.position = pos
    var mat = StandardMaterial3D.new()
    mat.albedo_color = warna
    mi.material_override = mat
    mi.set_meta("tipe", "Part")
    mi.set_meta("warna", warna)
    world.add_child(mi)
    if bisa_dipilih:
        objects.append(mi)
    return mi

func tambah_objek(tipe):
    jumlah[tipe] += 1
    var nama = tipe + str(jumlah[tipe])
    var pos = Vector3(randf_range(-8, 8), 2, randf_range(-8, 8))
    var warna = warna_list[randi() % warna_list.size()]
    var mi: MeshInstance3D
    if tipe == "Bola":
        mi = MeshInstance3D.new()
        mi.name = nama
        var mesh = SphereMesh.new()
        mesh.radius = 2.0
        mesh.height = 4
