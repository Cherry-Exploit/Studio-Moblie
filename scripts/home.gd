extends Control

func _ready():
    var games = await API.get_my_games()
    if games.is_empty():
        await API.post("/v1/games/first-place")
        games = await API.get_my_games()
    tampilkan_games(games)
