extends Control

const API = "https://api.mobile-studio.example.com"

func _ready():
    $BuatPlaceBaru.pressed.connect(_on_buat_place_baru_pressed)
    tampilkan_games()

func tampilkan_games():
    print("Ambil daftar game dari: ", API)

func _on_buat_place_baru_pressed():
    $BuatPlaceBaru.text = "Diklik!"
    print("Buat Place Baru diklik")
