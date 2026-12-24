extends MeshInstance3D

var brush_size = 5.0
var brush_strength = 1.0
var tool = "Add" # Add, Subtract, Smooth, Flatten, Paint

func apply_brush(world_pos: Vector3):
    match tool:
        "Add":
            print("Terrain naik di ", world_pos)
        "Subtract":
            print("Terrain turun di ", world_pos)
        "Smooth":
            print("Terrain dihalusin di ", world_pos)
        "Flatten":
            print("Terrain diratain di ", world_pos)
        "Paint":
            print("Terrain dicat di ", world_pos)
