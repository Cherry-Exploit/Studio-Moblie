extends Node

var api_key = ""
var connected = false

func connect_ai(key: String):
    api_key = key
    connected = true
    print("AI Connected")

func send_chat(prompt: String):
    if not connected:
        print("AI belum connect, masukin API Key di Settings")
        return
    print("[AI] Lagi mikir: ", prompt)
    # Nanti di sini kirim ke server AI,
    # balasannya JSON actions, langsung di-build Auto Accept

func apply_actions(actions):
    var workspace = get_tree().current_scene.get_node("Workspace")
    for a in actions:
        if a.type == "create_part":
            var part = MeshInstance3D.new()
            part.name = a.name
            part.position = Vector3(a.position[0], a.position[1], a.position[2])
            workspace.add_child(part)
    print("[AI] Selesai build")
