extends Control

var keyframes = {}
var current_time = 0.0
var duration = 2.0

func add_keyframe(joint_name: String, rotation: Vector3):
    if not keyframes.has(current_time):
        keyframes[current_time] = {}
    keyframes[current_time][joint_name] = rotation
    print("Keyframe ", current_time, "s: ", joint_name)

func play_animation():
    print("Play animasi, total keyframe: ", keyframes.size())

func publish_animation():
    print("Publish Animation, dapet Asset ID")
