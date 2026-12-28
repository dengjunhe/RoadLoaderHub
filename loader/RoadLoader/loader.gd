extends Node

const VERSION := "1.2.0"
var base := OS.get_executable_path().get_base_dir()
var mods := {}
var order: Array[String] = []
var messages: Array[String] = []
var panel: PanelContainer
var info: Label
var log_file: FileAccess

func note(message: String) -> void:
    messages.append(message)
    if messages.size() > 100:
        messages.pop_front()
    print("[RoadLoader] ", message)
    if log_file:
        log_file.store_line(message)
        log_file.flush()

func _enter_tree() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    log_file = FileAccess.open(base.path_join("RoadLoader/latest.log"), FileAccess.WRITE)
    note("RoadLoader " + VERSION + " | Godot " + str(Engine.get_version_info().string))
    call_deferred("start_mods")

func valid_id(value: Variant) -> bool:
    if typeof(value) != TYPE_STRING:
        return false
    var pattern := RegEx.create_from_string("^[a-z0-9][a-z0-9_-]*(?:[.][a-z0-9_-]+)*$")
    return value.length() <= 64 and pattern.search(value) != null and not value.contains("\n")

func start_mods() -> void:
    var pending := {}
    var list := base.path_join("RoadLoader/enabled.txt")
    if FileAccess.file_exists(list):
        for line in FileAccess.get_file_as_string(list).split("\n", false):
            var id := line.strip_edges()
            if id.is_empty():
                continue
            if not valid_id(id):
                note("Invalid ID in enabled.txt")
                continue
            var path := base.path_join("Mods").path_join(id)
            var file := path.path_join("mod.json")
            if not FileAccess.file_exists(file):
                note("Missing manifest: " + id)
                continue
            var data = JSON.parse_string(FileAccess.get_file_as_string(file))
            if typeof(data) != TYPE_DICTIONARY or typeof(data.get("id")) != TYPE_STRING or data.get("id") != id or typeof(data.get("name")) != TYPE_STRING or typeof(data.get("version")) != TYPE_STRING:
                note("Invalid manifest: " + id)
                continue
            if data.name.strip_edges().is_empty() or data.version.strip_edges().is_empty():
                note("Empty name or version: " + id)
                continue
            var deps = data.get("requires", [])
            if typeof(deps) != TYPE_ARRAY or not deps.all(valid_id):
                note("Invalid requires: " + id)
                continue
            pending[id] = deps
    while not pending.is_empty():
        var before := pending.size()
        for id in pending.keys():
            if pending[id].all(func(dep): return mods.has(dep)):
                pending.erase(id)
                load_mod(id)
        if pending.size() == before:
            for id in pending:
                note("Skipped " + id + " | missing, failed or cyclic: " + str(pending[id].filter(func(dep): return not mods.has(dep))))
            break
    note("Loaded: " + str(order.size()) + " | F8: status")
    make_panel()

func load_mod(id: String) -> void:
    var folder := base.path_join("Mods").path_join(id)
    var entry := folder.path_join("main.gd")
    if not FileAccess.file_exists(entry):
        note("Missing main.gd: " + id)
        return
    note("Starting " + id)
    var script = ResourceLoader.load(entry, "GDScript")
    if not script is GDScript or not script.can_instantiate() or not ClassDB.is_parent_class(script.get_instance_base_type(), "Node"):
        note("Invalid Node script: " + id)
        return
    for method in script.get_script_method_list():
        if method.name == &"_init" and method.args.size() > method.default_args.size():
            note("Constructor requires arguments: " + id)
            return
    var instance = script.new()
    if not is_instance_valid(instance):
        note("Cannot instantiate: " + id)
        return
    instance.set_meta("mod_dir", folder)
    instance.set_meta("mod_id", id)
    mods[id] = instance
    order.append(id)
    add_child(instance)
    note("Loaded " + id)

func caption(value: String, tint: String, size: int) -> Label:
    var label := Label.new()
    label.text = value
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_color_override("font_color", Color(tint))
    label.add_theme_font_size_override("font_size", size)
    return label

func make_panel() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 120
    add_child(layer)
    panel = PanelContainer.new()
    panel.position = Vector2(18, 56)
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var style := StyleBoxFlat.new()
    style.bg_color = Color("101e29f5")
    style.set_content_margin_all(17)
    style.set_corner_radius_all(10)
    style.border_width_left = 4
    style.border_color = Color("ffaf65")
    panel.add_theme_stylebox_override("panel", style)
    var stack := VBoxContainer.new()
    stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
    stack.add_theme_constant_override("separation", 7)
    panel.add_child(stack)
    stack.add_child(caption("RoadLoader    /    " + VERSION + "      [F8]", "ffb370", 19))
    stack.add_child(caption("MODS LOADED    " + str(order.size()), "78debd", 14))
    info = caption("", "ebf1f3", 14)
    info.clip_text = true
    info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    info.custom_minimum_size.x = 346
    stack.add_child(info)
    stack.add_child(caption("Dengjunhe     /     Bilibili  323900695", "a7bfcb", 13))
    panel.hide()
    layer.add_child(panel)

func _input(event: InputEvent) -> void:
    if panel and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8:
        var view := get_viewport().get_visible_rect().size
        var lines := clampi(int((view.y - 212) / 23.0), 1, 14)
        info.custom_minimum_size.x = clampf(view.x - 82, 210, 365)
        var history := messages.filter(func(line): return not line.begins_with("Starting ") and not line.begins_with("RoadLoader ") and not line.begins_with("Loaded: "))
        info.text = "No selected mods" if history.is_empty() else "\n".join(history.slice(-lines))
        panel.reset_size()
        panel.visible = not panel.visible
