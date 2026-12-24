extends Control

const API = "https://api.mobile-studio.example.com"

func _ready():
    tampilkan_games()

func tampilkan_games():
    print("Ambil daftar game dari: ", API)

func _on_buat_place_baru_pressed():
    print("Buat Place Baru diklik")
