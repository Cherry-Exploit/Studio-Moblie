extends Control

var jumlah_part = 0
var jumlah_bola = 0
var jumlah_spawn = 0

func _ready():
    $Kembali.pressed.connect(_on_kembali_pressed)
    $Play.pressed.connect(_on_play_pressed)
    $Stop.pressed.connect(_on_stop_pressed)
    $Save.pressed.connect(_on_save_pressed)
    $TambahPart.pressed.connect(_on_tambah_part_pressed)
    $TambahBola.pressed.connect(_on_tambah_bola_pressed)
    $TambahSpawn.pressed.connect(_on_tambah_spawn_pressed)

func _on_kembali_pressed():
    get_tree().change_scene_to_file("res://scenes/Home.tscn")

func _on_play_pressed():
    $ViewportLabel.text = "▶ Playing..."

func _on_stop_pressed():
    $ViewportLabel.text = "Baseplate"

func _on_save_pressed():
    $ViewportLabel.text = "Saved!"

func _on_tambah_part_pressed():
    jumlah_part += 1
    $ExplorerList.text += "\n  Part" + str(jumlah_part)
    $ViewportLabel.text = "Part" + str(jumlah_part) + " ditambah"

func _on_tambah_bola_pressed():
    jumlah_bola += 1
    $ExplorerList.text += "\n  Bola" + str(jumlah_bola)
    $ViewportLabel.text = "Bola" + str(jumlah_bola) + " ditambah"

func _on_tambah_spawn_pressed():
    jumlah_spawn += 1
    $ExplorerList.text += "\n  Spawn" + str(jumlah_spawn)
    $ViewportLabel.text = "Spawn" + str(jumlah_spawn) + " ditambah"
