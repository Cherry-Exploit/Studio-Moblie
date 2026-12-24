extends Control

var selected_gui = null
var dragging = false

func add_gui(type: String):
    var gui: Control
    match type:
        "Frame":
            gui = Panel.new()
        "TextLabel":
            gui = Label.new()
            gui.text = "TextLabel"
        "TextButton":
            gui = Button.new()
            gui.text = "Klik Aku"
        "TextBox":
            gui = LineEdit.new()
            gui.placeholder_text = "Ketik..."
    gui.position = Vector2(200, 150)
    gui.size = Vector2(200, 80)
    add_child(gui)
    selected_gui = gui
