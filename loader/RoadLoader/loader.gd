extends Node

const VERSION := "1.3.0"
const API_VERSION := 1

# Each entry receives its own context before it enters the scene tree.
var _contexts := {}
var _bindings := {}
var _finished := false
var _world_token := 0
var _player_token := 0
var _toast: Label
var _toast_left := 0.0
var _font: SystemFont
var _overlay: CanvasLayer
var _loaded_label: Label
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
    make_panel()
    var pending := {}
    var versions := {}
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
            var parser := JSON.new()
            if parser.parse(FileAccess.get_file_as_string(file)) != OK:
                note("Invalid mod.json: " + id + " | line " + str(parser.get_error_line()) + " " + parser.get_error_message())
                continue
            var data = parser.data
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
            if data.has("apiVersion"):
                var level = data.apiVersion
                if typeof(level) not in [TYPE_INT, TYPE_FLOAT] or level != API_VERSION:
                    note("Skipped " + id + " | unsupported apiVersion (expected 1)")
                    continue
            versions[id] = data.version
            pending[id] = deps
    while not pending.is_empty():
        var before := pending.size()
        for id in pending.keys():
            if pending[id].all(func(dep): return mods.has(dep)):
                pending.erase(id)
                load_mod(id, versions[id])
        if pending.size() == before:
            for id in pending:
                note("Skipped " + id + " | missing, failed or cyclic: " + str(pending[id].filter(func(dep): return not mods.has(dep))))
            break
    note("Loaded: " + str(order.size()) + " | F8: status")
    _loaded_label.text = "MODS LOADED    " + str(order.size())
    _finished = true
    for id in order.duplicate():
        if _contexts.has(id):
            _contexts[id].mods_ready.emit()
    _check_world()

func load_mod(id: String, mod_version: String = "") -> void:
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
    var api := ModAPI.new(self, id, folder, mod_version)
    instance.set_meta("road_api", api)
    instance.tree_exiting.connect(_forget_mod.bind(id), CONNECT_ONE_SHOT)
    _contexts[id] = api
    mods[id] = instance
    order.append(id)
    add_child(instance)
    if mods.has(id):
        note("Loaded " + id)

func caption(value: String, tint: String, size: int) -> Label:
    var label := Label.new()
    label.text = value
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_font_override("font", _font)
    label.add_theme_color_override("font_color", Color(tint))
    label.add_theme_font_size_override("font_size", size)
    return label

func make_panel() -> void:
    _font = SystemFont.new()
    _font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "Segoe UI"])
    if not is_instance_valid(_overlay):
        _make_overlay()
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
    _loaded_label = caption("MODS LOADED    0", "78debd", 14)
    stack.add_child(_loaded_label)
    info = caption("", "ebf1f3", 14)
    info.clip_text = true
    info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    info.custom_minimum_size.x = 346
    stack.add_child(info)
    stack.add_child(caption("Dengjunhe     /     Bilibili  323900695", "a7bfcb", 13))
    panel.hide()
    _overlay.add_child(panel)

func _input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    if panel and event.keycode == KEY_F8:
        var view := get_viewport().get_visible_rect().size
        var lines := clampi(int((view.y - 212) / 23.0), 1, 14)
        info.custom_minimum_size.x = clampf(view.x - 82, 210, 365)
        var history := messages.filter(func(line): return not line.begins_with("Starting ") and not line.begins_with("RoadLoader ") and not line.begins_with("Loaded: "))
        info.text = "No selected mods" if history.is_empty() else "\n".join(history.slice(-lines))
        panel.reset_size()
        panel.visible = not panel.visible
        if panel.visible:
            _toast.hide()
            _toast_left = 0.0
        return
    if _bindings.is_empty():
        return
    var key: int = event.get_keycode_with_modifiers()
    if not _bindings.has(key) or not _can_play():
        return
    var binding: Dictionary = _bindings[key]
    var handler: Callable = binding.handler
    if not handler.is_valid() or not _live(binding.id):
        _bindings.erase(key)
        return
    get_viewport().set_input_as_handled()
    handler.call()

# v1 runtime. Existing mods can keep using mods, note(), mod_id and mod_dir.
func _make_overlay() -> void:
    _overlay = CanvasLayer.new()
    _overlay.layer = 120
    add_child(_overlay)
    _toast = caption("", "fff3db", 18)
    var background := StyleBoxFlat.new()
    background.bg_color = Color("091b28ef")
    background.set_content_margin_all(11)
    background.set_corner_radius_all(9)
    background.border_width_left = 4
    background.border_color = Color("78debd")
    _toast.add_theme_stylebox_override("normal", background)
    _toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _toast.clip_text = true
    _toast.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    _toast.hide()
    _overlay.add_child(_toast)
    _toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
    _toast.offset_top = 92
    _toast.offset_bottom = 146

func _notify(id: String, text: String, seconds: float) -> void:
    if not is_instance_valid(_toast):
        return
    var width := clampf(get_viewport().get_visible_rect().size.x - 48.0, 100.0, 600.0)
    _toast.offset_left = -width * 0.5
    _toast.offset_right = width * 0.5
    _toast.text = text.strip_edges().replace("\n", " ").replace("\r", " ").left(180)
    _toast_left = clampf(seconds, 0.5, 10.0) if is_finite(seconds) else 3.0
    if not panel.visible:
        _toast.show()
    _contexts[id].log(_toast.text)

func _live(id: String) -> bool:
    var n = mods.get(id)
    return is_instance_valid(n) and n.is_inside_tree() and not n.is_queued_for_deletion()

func _forget_mod(id: String) -> void:
    for key in _bindings.keys():
        if _bindings[key].id == id:
            _bindings.erase(key)
    _contexts.erase(id)
    mods.erase(id)
    order.erase(id)
    if is_instance_valid(_loaded_label):
        _loaded_label.text = "MODS LOADED    " + str(order.size())

func _bind_key(id: String, key: int, handler: Callable) -> bool:
    var code := key & KEY_CODE_MASK
    var mask := KEY_CODE_MASK | KEY_MASK_ALT | KEY_MASK_SHIFT | KEY_MASK_CTRL | KEY_MASK_META
    if key <= 0 or (key & ~mask) != 0 or code in [0, KEY_UNKNOWN, KEY_ESCAPE, KEY_F8, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]:
        _contexts[id].log("Invalid or reserved key: " + str(key))
        return false
    if not handler.is_valid() or handler.get_argument_count() != 0:
        _contexts[id].log("Key handler must be a zero-argument Callable")
        return false
    if _bindings.has(key):
        var old: Dictionary = _bindings[key]
        if old.handler.is_valid() and _live(old.id):
            _contexts[id].log("Key already bound by " + old.id)
            return false
    _bindings[key] = {"id":id, "handler":handler}
    return true

func _unbind_key(id: String, key: int) -> bool:
    if not _bindings.has(key) or _bindings[key].id != id:
        return false
    return _bindings.erase(key)

func _play_world():
    var scene = get_tree().current_scene
    if not is_instance_valid(scene) or not scene.is_inside_tree() or scene.is_queued_for_deletion():
        return null
    if not scene.has_method("item_scenes") or scene.get("menu_mode") != false:
        return null
    var player = scene.get("player")
    if not is_instance_valid(player) or not player.is_inside_tree() or player.is_queued_for_deletion():
        return null
    var net = get_node_or_null("/root/Net")
    if net:
        for method in [&"is_online", &"is_connected_session", &"is_joining", &"is_hosting"]:
            if not net.has_method(method) or net.call(method):
                return null
    return scene

func _can_play() -> bool:
    if not _finished or get_tree().paused or get_tree().root.has_meta("road_tool_dialog"):
        return false
    var menu = get_node_or_null("/root/Menu")
    if menu and menu.has_method("is_open") and menu.is_open():
        return false
    var focus = get_viewport().gui_get_focus_owner()
    return not (focus is LineEdit or focus is TextEdit) and _play_world() != null

func _check_world() -> void:
    var world = _play_world()
    var player = world.get("player") if world else null
    var next_world: int = world.get_instance_id() if world else 0
    var next_player: int = player.get_instance_id() if player else 0
    if next_world == _world_token and next_player == _player_token:
        return
    var leaving := _world_token != 0
    _world_token = next_world
    _player_token = next_player
    if leaving:
        if _toast:
            _toast.hide()
        for id in order.duplicate():
            if _live(id):
                _contexts[id].world_exited.emit()
    if next_world:
        for id in order.duplicate():
            if not is_instance_valid(world) or not is_instance_valid(player):
                return
            if _live(id):
                _contexts[id].world_entered.emit(world, player)

func _process(delta: float) -> void:
    if _finished and not _contexts.is_empty():
        _check_world()
    if _toast_left > 0.0:
        _toast_left -= delta
        if _toast_left <= 0.0 and is_instance_valid(_toast):
            _toast.hide()

# Public RoadLoader API v1, available via get_meta("road_api") during _ready().
class ModAPI:
    extends RefCounted

    signal mods_ready
    signal world_entered(world: Node, player: Node)
    signal world_exited

    const DATA_ROOT := "user://RoadLoader/config"
    const MAX_CONFIG := 65536
    var _loader
    var _id: String
    var _folder: String
    var _version: String

    var api_version: int:
        get: return API_VERSION
    var loader_version: String:
        get: return VERSION
    var mod_id: String:
        get: return _id
    var mod_dir: String:
        get: return _folder
    var mod_version: String:
        get: return _version
    var config_path: String:
        get: return DATA_ROOT.path_join("mod_" + _id + ".json")

    func _init(loader: Node, id: String, folder: String, version: String) -> void:
        _loader = loader
        _id = id
        _folder = folder
        _version = version

    func _alive() -> bool:
        return is_instance_valid(_loader) and _loader._contexts.get(_id) == self and _loader._live(_id)

    func log(message: String) -> void:
        if is_instance_valid(_loader):
            _loader.note("[" + _id + "] " + message.replace("\n", " ").replace("\r", " ").left(480))

    func notify(message: String, seconds: float = 3.0) -> void:
        if _alive():
            _loader._notify(_id, message, seconds)

    func get_mod(id: String) -> Node:
        if _alive() and _loader._live(id):
            return _loader.mods[id]
        return null

    func get_world() -> Node:
        return _loader._play_world() if _alive() else null

    func get_player() -> Node:
        var world := get_world()
        return world.get("player") if world else null

    func is_playing() -> bool:
        return _alive() and _loader._can_play()

    func bind_key(key: int, handler: Callable) -> bool:
        return _alive() and _loader._bind_key(_id, key, handler)

    func unbind_key(key: int) -> bool:
        return _alive() and _loader._unbind_key(_id, key)

    func file_path(relative: String) -> String:
        if relative.is_empty() or relative.length() > 240 or relative.contains("\\") or relative.contains(":"):
            return ""
        for part in relative.split("/"):
            if part.is_empty() or part != part.strip_edges() or part.ends_with(".") or not part.is_valid_filename():
                return ""
        return _folder.path_join(relative)

    func read_config(defaults: Dictionary = {}) -> Dictionary:
        var result := defaults.duplicate(true)
        if not FileAccess.file_exists(config_path):
            return result
        var file := FileAccess.open(config_path, FileAccess.READ)
        if not file or file.get_length() > MAX_CONFIG:
            self.log("Cannot read config or config exceeds 64 KiB")
            return result
        var parser := JSON.new()
        var parsed := parser.parse(file.get_as_text())
        file.close()
        if parsed == OK and parser.data is Dictionary:
            result.merge(parser.data, true)
        else:
            self.log("配置格式错误，已使用默认值。请检查 " + config_path)
        return result

    # Reject object references, unsupported types, non-finite numbers and deep/cyclic graphs.
    func _encodable(value: Variant, depth: int, budget: Array) -> bool:
        budget[0] -= 1
        if budget[0] < 0 or depth > 24:
            return false
        match typeof(value):
            TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
                return true
            TYPE_FLOAT:
                return is_finite(value)
            TYPE_DICTIONARY:
                for key in value:
                    if not key is String or not _encodable(value[key], depth + 1, budget):
                        return false
                return true
            TYPE_ARRAY:
                for item in value:
                    if not _encodable(item, depth + 1, budget):
                        return false
                return true
        return false

    func save_config(data: Dictionary) -> bool:
        if not _encodable(data, 0, [MAX_CONFIG]):
            self.log("Config must contain JSON values and string keys, depth <= 24")
            return false
        var raw := JSON.stringify(data, "", true, true).to_utf8_buffer()
        if raw.size() > MAX_CONFIG:
            self.log("Config exceeds 64 KiB")
            return false
        var dir := ProjectSettings.globalize_path(DATA_ROOT)
        if DirAccess.make_dir_recursive_absolute(dir) != OK:
            self.log("Cannot create config directory")
            return false
        var target := ProjectSettings.globalize_path(config_path)
        var temp := target + ".tmp"
        var file := FileAccess.open(temp, FileAccess.WRITE)
        if not file:
            self.log("Cannot open config for writing")
            return false
        var ok := file.store_buffer(raw)
        file.flush()
        ok = ok and file.get_error() == OK and file.get_length() == raw.size()
        file.close()
        if ok and DirAccess.rename_absolute(temp, target) == OK:
            return true
        DirAccess.remove_absolute(temp)
        self.log("Could not save config")
        return false
