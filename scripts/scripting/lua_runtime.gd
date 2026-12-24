extends Node

func _ready():
    run_all_scripts()

func run_all_scripts():
    var workspace = get_parent().get_node("Workspace")
    for obj in workspace.get_children():
        if obj.has_meta("source"):
            run_script(obj.get_meta("source"), obj)

func run_script(source: String, script_node):
    print("[Lua] Jalanin script: ", script_node.name)
    # Mesin LuaAPI jalanin source-nya di sini
    # print(), wait(), Instance.new(), require() disediain ke Lua
    print(source)
