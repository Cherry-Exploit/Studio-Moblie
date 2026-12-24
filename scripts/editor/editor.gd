extends Node3D

var selected = null

func add_part():
    var part = MeshInstance3D.new()
    part.mesh = BoxMesh.new()
    part.name = "Part"
    part.position = Vector3(0, 5, 0)
    $Workspace.add_child(part)
    selected = part
    save_map()

func save_map():
    var data = []
    for obj in $Workspace.get_children():
        data.append({
            "name": obj.name,
            "position": [obj.position.x, obj.position.y, obj.position.z]
        })
    var file = FileAccess.open("user://map.json", FileAccess.WRITE)
    file.store_string(JSON.stringify(data))
    print("Map ke-save otomatis")
