extends Node

const PORT = 7777

func host_game(max_players = 12):
    var peer = ENetMultiplayerPeer.new()
    peer.create_server(PORT, max_players)
    multiplayer.multiplayer_peer = peer
    multiplayer.peer_connected.connect(_on_player_join)
    print("Server jalan, temen bisa join")

func join_game(ip: String):
    var peer = ENetMultiplayerPeer.new()
    peer.create_client(ip, PORT)
    multiplayer.multiplayer_peer = peer
    print("Nyambung ke server ", ip)

func _on_player_join(id):
    print("Player join: ", id)

@rpc("any_peer", "call_local")
func send_chat(username: String, message: String):
    print(username, ": ", message)
