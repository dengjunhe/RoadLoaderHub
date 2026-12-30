extends Node

# 长途旅行 · 简体中文 / Dengjunhe
# Translation is scoped to the game's UI. English action IDs, settings, filenames
# and editable text remain the game's own values.
const DOMAIN := &"road.zh-cn.ui"
const CONTROLS := &"road.zh-cn.control"
const PLAIN := &"road.zh-cn.literal"
const TABLES := ["interface", "tips", "play", "items", "developer", "keys"]

class Chinese:
    extends Translation

    var words: Dictionary = {}
    var templates: Array = []
    var active := true
    var fraction_rx := RegEx.create_from_string(r"^(\d+) of (\d+)$")
    var count_rx := RegEx.create_from_string(r"^(\d+)(?: / (\d+))? (map|game|save|player)s?$")
    var progress_rx := RegEx.create_from_string(r"^(Loading|Baking shaders|Saving|Joining|Connecting)\.{3}\s*(\d+\s*%)$")
    var save_rx := RegEx.create_from_string('^(Overwrite|Load|Delete|Rename|Save over) "(.+)"([?]?)$')
    var stamp_rx := RegEx.create_from_string(r"(?s)^(.*?)\nSaved ([^\n]+), played ([^\n]+)$")
    var icon_rx := RegEx.create_from_string(r"^(Hold )?(\[[^\]\n]{1,60}\](?: *\+ *\[[^\]\n]{1,60}\])?)( +)(.+)$")
    var percent_rx := RegEx.create_from_string(r"^(Battery|Spray paint|Fuel|Water|Oil|Coolant|Health|Ammo|Engine oil|Paint):\s*(.+)$")
    var control_rx := RegEx.create_from_string(r"^Press (?:a key, combination or mouse button|a gamepad button(?: or axis)?) for (.+?)\.  Esc: cancel,  Delete: remove$")
    var part_rx := RegEx.create_from_string(r"^(Pick up|Take off|Put on|Remove|Attach|Install|Grab|Open|Close|Use)(?:: | the | )(.+)$")
    var coord_rx := RegEx.create_from_string(r"^(StartCar|Bike[0-9]{2}|Car[0-9]{2}|Bus[0-9]{2})  ([0-9.,]+) (m|km)$")
    var binding_rx := RegEx.create_from_string(r"\{[^}]+\}")
    var tip_prefixes := {}
    var fluid_words := {
        "Empty":"空", "Water":"水", "Oil":"机油", "Petrol":"汽油", "Gasoline":"汽油",
        "Diesel":"柴油", "Alcohol":"酒精", "Gas":"汽油", "Coolant":"冷却液",
        "Blood":"血液", "Piss":"尿液", "Urine":"尿液", "Beer":"啤酒", "Fuel":"燃油",
        "Air":"空气", "Milk":"牛奶", "Mix":"混合液"
    }

    func add_key_template(source: String, target: String) -> void:
        # The binding shown in a tooltip can be changed by the player. Capture
        # the game's current key names instead of assuming factory bindings.
        var pattern := "^"
        var offset := 0
        var tags := []
        var first := source.get_slice("{", 0)
        for m in binding_rx.search_all(source):
            pattern += "\\Q" + source.substr(offset, m.get_start() - offset) + "\\E(.+?)"
            tags.append(m.get_string())
            offset = m.get_end()
        pattern += "\\Q" + source.substr(offset) + "\\E$"
        var rx := RegEx.create_from_string(pattern)
        if rx.is_valid() and tags.size() > 0:
            templates.append([first, rx, target, tags])
            tip_prefixes[first.substr(0, 3)] = true

    func _keys(s: String) -> String:
        if not tip_prefixes.has(s.substr(0, 3)):
            return ""
        for row in templates:
            if not s.begins_with(row[0]):
                continue
            var hit: RegExMatch = row[1].search(s)
            if not hit:
                continue
            var out: String = row[2]
            for i in row[3].size():
                var key := hit.get_string(i + 1)
                out = out.replace(row[3][i], words.get(key, key))
            return out
        return ""

    func _get_message(src_message: StringName, _context: StringName) -> StringName:
        if not active:
            return &""
        if words.has(src_message):
            return words[src_message]
        var s := String(src_message)
        if s.length() < 2:
            return &""
        return StringName(dynamic(s))

    func local(s: String) -> String:
        return words.get(s, s)

    func dynamic(s: String) -> String:
        if s.begins_with("Besides Godot Engine (below), this game uses:"):
            return "除下方列出的 Godot 引擎外，本游戏还使用了以下项目。" + s.substr(s.find(":") + 1)
        if s.length() > 1600:
            return ""
        if s[0].is_valid_int():
            var fraction := fraction_rx.search(s)
            if fraction:
                return fraction.get_string(1) + " / " + fraction.get_string(2)
            var count := count_rx.search(s)
            if count:
                var n := count.get_string(1)
                if count.get_string(2):
                    n += " / " + count.get_string(2)
                return n + {"map":" 张地图", "save":" 个存档", "game":" 个房间", "player":" 名玩家"}[count.get_string(3)]
        var steam := "Players on Steam. You can invite friends. Your name there: "
        if s.begins_with(steam):
            return "与 Steam 玩家联机，可以邀请好友。当前昵称为「" + s.trim_prefix(steam).trim_suffix(".") + "」。"
        if s.begins_with("WebRTC: ") or s.begins_with("Steam: ") or s.begins_with("LAN: "):
            var status := s.substr(s.find(": ") + 2)
            if words.has(status):
                return local(s.get_slice(":", 0)) + "　" + local(status)
        if s.contains("..."):
            var progress := progress_rx.search(s)
            if progress:
                return local(progress.get_string(1) + "...") + " " + progress.get_string(2)
        if s.begins_with("Reset "):
            var confirm := s.ends_with("? Press again")
            var page := s.trim_prefix("Reset ").trim_suffix("? Press again")
            if words.has(page):
                return ("再次点击确认重置" if confirm else "重置") + local(page) + "设置"
        if s.contains('"'):
            var ask := save_rx.search(s)
            if ask:
                var verb := local(ask.get_string(1))
                var name := "「" + ask.get_string(2) + "」"
                return ("确定要" + verb + name + "吗？") if ask.get_string(3) else verb + name
        if s.contains("\nSaved "):
            var info := stamp_rx.search(s)
            if info:
                return info.get_string(1) + "\n保存于 " + info.get_string(2) + "，已游玩 " + info.get_string(3)
        if s.begins_with("Press "):
            var remap := control_rx.search(s)
            if remap:
                var pad := s.begins_with("Press a gamepad")
                return "请为「%s」按下%s。Esc 取消，Delete 清除" % [local(remap.get_string(1)), "手柄按键" if pad else "按键、组合键或鼠标键"]
        if s.begins_with("Sets the settings below") and s.ends_with(")."):
            for level in ["Low", "Medium", "High"]:
                if s.ends_with("(" + level + ")."):
                    return "一次调整最影响性能的选项。低画质优先保证帧率，高画质保留更多细节。之后仍可单独调整。\n自动模式根据本机性能选择了" + local(level) + "画质。"
        if s.begins_with("Player: "):
            return "当前玩家　" + s.trim_prefix("Player: ")
        if s.ends_with(" m") or s.ends_with(" km"):
            var at := coord_rx.search(s)
            if at:
                var id := at.get_string(1)
                var prefix := "初始车辆" if id == "StartCar" else id.replace("Bike","两轮车 ").replace("Car","汽车 ").replace("Bus","巴士 ")
                return prefix + "  " + at.get_string(2) + (" 米" if at.get_string(3) == "m" else " 公里")
        if s.ends_with(")") and s.contains(" ("):
            var split := s.rfind(" (")
            var key := s.left(split)
            var category := s.substr(split + 2).trim_suffix(")")
            if words.has(key) and words.has(category):
                return local(key) + "（" + local(category) + "）"
        if s.contains(" l)") or s.contains("% ") or s.contains(" l[") or s.contains(" l\n"):
            var result := liquid(s)
            if result != s:
                return result
        var tip := _keys(s)
        if tip:
            return tip
        if s.begins_with("Key: ") and not "\n" in s:
            return "快捷键 " + local(s.trim_prefix("Key: "))
        return ""

    func liquid(s: String) -> String:
        # Preserve the game's colour tags, volume, units and percentages.
        var out := s
        for name in fluid_words:
            out = out.replace(name, fluid_words[name])
        return out

    func hud_line(raw: String) -> String:
        if raw.is_empty():
            return raw
        var match_key := icon_rx.search(raw)
        if match_key:
            var held := "按住 " if match_key.get_string(1) else ""
            return held + match_key.get_string(2) + match_key.get_string(3) + action(match_key.get_string(4))
        return action(raw)

    func action(s: String) -> String:
        if s == "Open":
            return "打开"
        if s == "Touch":
            return "触摸"
        if words.has(s):
            return words[s]
        var value := percent_rx.search(s)
        if value:
            return local(value.get_string(1)) + "　" + value.get_string(2)
        var part := part_rx.search(s)
        if part:
            var noun := part.get_string(2)
            var label := local(noun)
            if label == noun:
                label = local(noun.capitalize())
            if label != noun and label != noun.capitalize():
                return action(part.get_string(1)) + label
        return s

var api
var zh := Chinese.new()
var fallback := SystemFont.new()
var fonts: Array = []
var bound: Dictionary = {}
var menu: Node
var hud: Node
var radial: Node
var search_list: Node
var control_text := Translation.new()
var en_tips := PackedStringArray()
var cn_tips := PackedStringArray()
var drew_tips := false
var ring_original := {}
var ring_heading := ""
var ring_items: Array = []
var toggle_pending := false
var installed := false

func _ready() -> void:
    api = get_meta("road_api", null)
    if not api:
        return
    process_mode = Node.PROCESS_MODE_ALWAYS
    process_priority = 900
    menu = get_node_or_null("/root/Menu")
    if not menu or not _load_text():
        api.log("未找到菜单或翻译文件，保留游戏原文。")
        return
    if TranslationServer.has_domain(DOMAIN) or TranslationServer.has_domain(CONTROLS) or TranslationServer.has_domain(PLAIN):
        api.log("已存在同名翻译域，本次不重复加载。")
        return
    installed = true
    zh.locale = TranslationServer.get_locale()
    control_text.locale = zh.locale
    control_text.add_message("Touch", "擦拭")
    control_text.add_message("Look", "视角控制")
    var initials := {"T":"长", "V":"车", "C":"角", "M":"镜"}
    for initial in initials:
        control_text.add_message(initial, initials[initial])
    TranslationServer.get_or_add_domain(PLAIN)
    TranslationServer.get_or_add_domain(DOMAIN).add_translation(zh)
    TranslationServer.get_or_add_domain(CONTROLS).add_translation(control_text)
    fallback.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "Source Han Sans SC", "SimHei", "SimSun"])
    fallback.font_weight = 600
    _ensure_font(ThemeDB.fallback_font)
    _ensure_font(ThemeDB.get_default_theme().default_font)
    get_tree().node_added.connect(_added)
    get_tree().node_removed.connect(_removed)
    get_tree().process_frame.connect(_restore_draw_text)
    for root_id in ["/root/Menu", "/root/TldMainMenu", "/root/Views", "/root/TldWorld", "/root/Touch"]:
        var root := get_node_or_null(root_id)
        if not root:
            continue
        _added(root)
        for n in root.find_children("*", "Control", true, false):
            _added(n)
        for n in root.find_children("*", "PopupMenu", true, false):
            _added(n)
    _find_hud()
    api.mods_ready.connect(_place_fps)
    api.world_entered.connect(_entered)
    api.world_exited.connect(_left)
    api.log("简体中文已加载　%d 条译文　Ctrl+F10 临时切换语言" % (zh.words.size() + zh.templates.size()))

func _load_text() -> bool:
    for part in TABLES:
        var base: String = api.mod_dir
        var path := base.path_join("i18n").path_join(part + ".json")
        if not FileAccess.file_exists(path):
            return false
        var data = JSON.parse_string(FileAccess.get_file_as_string(path))
        if not data is Dictionary or data.is_empty():
            return false
        for k in data:
            if not k is String or not data[k] is String or data[k].is_empty():
                return false
            if part == "keys":
                zh.add_key_template(k, data[k])
            else:
                zh.words[k] = data[k]
    return true

func _ensure_font(f: Font) -> void:
    if not f or f == fallback or f.fallbacks.has(fallback) or f.has_char(0x4e2d):
        return
    f.fallbacks = f.fallbacks + [fallback]
    fonts.append(weakref(f))

func _added(n: Node) -> void:
    if not installed:
        return
    if n is CanvasLayer and n.name == &"Hud":
        _find_hud.call_deferred()
    if not (n is Control or n is PopupMenu):
        return
    var path := String(n.get_path())
    if path == "/root/Views/Ring":
        radial = n
    if n.name == &"MapPage" and path.begins_with("/root/Menu/"):
        _watch_map.call_deferred(weakref(n))
    if n.name == &"BindingsList" and path.begins_with("/root/Menu/"):
        search_list = n
        _connect_search.call_deferred(weakref(n))
    if not (n is Label or n is RichTextLabel or n is Button or n is LineEdit or n is TabBar or n is PopupMenu or n is ItemList or (n is Control and n.tooltip_text != "")):
        return
    var belongs := path.begins_with("/root/Menu/") or path.begins_with("/root/TldMainMenu/") or path.begins_with("/root/Views/") or path.begins_with("/root/Touch/")
    if path.begins_with("/root/TldWorld/"):
        belongs = "/Fluids/" in path or "/Needs/" in path or "/Hud/" in path
    if not belongs and n is Label and n.theme_type_variation == &"TooltipLabel":
        var over := get_viewport().gui_get_hovered_control()
        belongs = is_instance_valid(over) and is_instance_valid(menu) and menu.is_ancestor_of(over)
    if not belongs:
        return
    # Dynamic pages finish creating and styling controls after tree_entered.
    _attach.call_deferred(weakref(n))

func _private(n: Node, path: String) -> bool:
    # Save names and server/player entries are user content, even if their
    # spelling happens to coincide with an English command or item.
    if "/BindingsList/" in path and n is Button and n.text in ["Start", "Back", "Delete", "Home", "End", "Insert", "Menu"]:
        return true
    if "/Save_" in path and n is Label:
        return true
    if "/NetPage/" in path and is_instance_valid(menu) and menu.has_method("get_page"):
        var net = menu.get_page("multiplayer")
        if net:
            var games = net.get("games_box")
            if is_instance_valid(games) and games.is_ancestor_of(n):
                return true
            var session = net.get("session")
            if is_instance_valid(session):
                var players = session.get("players_box")
                if is_instance_valid(players) and players.is_ancestor_of(n):
                    return true
    if n is LineEdit and not n.placeholder_text in ["Search", "Search...", "a whole number", "K7QF2M or 192.168.1.20", "Password (optional)", "Password", "None", "The server's (or public STUN)", "An action, or a key (Space, RMB, Num 1...)"]:
        return true
    return false

func _attach(ref: WeakRef) -> void:
    var n = ref.get_ref()
    if not installed or not is_instance_valid(n) or not n.is_inside_tree() or n.is_queued_for_deletion():
        return
    if bound.has(n.get_instance_id()) or n.get_translation_domain() not in [&"", DOMAIN, CONTROLS, PLAIN]:
        return
    var path := String(n.get_path())
    if n is Control:
        _ensure_font(n.get_theme_font("normal_font" if n is RichTextLabel else "font"))
        if n is RichTextLabel:
            _ensure_font(n.get_theme_font("bold_font"))
    elif n is PopupMenu:
        _ensure_font(n.get_theme_font("font"))
    var id := DOMAIN
    if _private(n, path):
        id = PLAIN
    elif n is Label and (("/BindingsList/rub/" in path and n.text == "Touch") or ("/Controls/Rows/" in path and n.text == "Look")):
        id = CONTROLS
    if n is Label and "/MapPage/" in path and "/Map_" in path:
        if zh.words.has(n.text):
            _style_map_label(n)
        elif n.text in ["T", "V", "C", "M"]:
            id = CONTROLS
    bound[n.get_instance_id()] = ref
    n.set_translation_domain(id)
    n.notification(NOTIFICATION_TRANSLATION_CHANGED)
    if zh.active and n is Label and n.theme_type_variation == &"TooltipLabel" and n.get_parent() is PopupPanel:
        _size_tooltip.call_deferred(weakref(n))

func _removed(n: Node) -> void:
    if n is Control or n is PopupMenu:
        if tile_styles.has(n.get_instance_id()):
            _reset_tile(n)
            tile_styles.erase(n.get_instance_id())
        if bound.erase(n.get_instance_id()) and n.get_translation_domain() in [DOMAIN, CONTROLS, PLAIN]:
            n.set_translation_domain(&"")

func _find_hud() -> void:
    var game := get_node_or_null("/root/TldWorld")
    if game and not game.get("menu_mode"):
        _entered(game, null)
    if not is_instance_valid(radial):
        radial = get_node_or_null("/root/Views/Ring")
    _watch_ring()

func _entered(game: Node, _player: Node) -> void:
    hud = game.get_node_or_null("Hud")
    if is_instance_valid(hud) and not hud.get("_tips") is PackedStringArray:
        hud = null
    radial = get_node_or_null("/root/Views/Ring")
    _watch_ring()
    if is_instance_valid(hud):
        _watch_slots.call_deferred()

func _left() -> void:
    _unwatch_slots()
    _restore_draw_text()
    _restore_ring()
    hud = null

func _input(event: InputEvent) -> void:
    if not installed or not event is InputEventKey or not event.pressed or event.echo:
        return
    if event.keycode != KEY_F10 or not event.ctrl_pressed or event.alt_pressed or event.shift_pressed or event.meta_pressed:
        return
    var focus := get_viewport().gui_get_focus_owner()
    if focus is LineEdit or focus is TextEdit or (is_instance_valid(menu) and menu.get("capturing_input")):
        return
    if is_instance_valid(search_list) and search_list.has_method("is_listening") and search_list.is_listening():
        return
    get_viewport().set_input_as_handled()
    if not toggle_pending:
        toggle_pending = true
        _toggle.call_deferred()

func _toggle() -> void:
    toggle_pending = false
    if not installed:
        return
    _restore_draw_text()
    _restore_ring()
    zh.active = not zh.active
    _sync_ring()
    _redraw_ring()
    if is_instance_valid(slot_view):
        slot_view.queue_redraw()
    var domain := TranslationServer.get_or_add_domain(CONTROLS)
    if zh.active:
        domain.add_translation(control_text)
    else:
        domain.remove_translation(control_text)
    for ref in bound.values():
        var n = ref.get_ref()
        if is_instance_valid(n) and n.is_inside_tree() and not n.is_queued_for_deletion():
            n.notification(NOTIFICATION_TRANSLATION_CHANGED)
    _refresh_map_styles()
    if is_instance_valid(search_list) and search_list.has_method("_show_found"):
        search_list._show_found()
        _filter_search()
    api.notify("简体中文　·　Ctrl+F10" if zh.active else "English  ·  Ctrl+F10", 1.7)

func _exit_tree() -> void:
    if not installed:
        return
    installed = false
    if is_instance_valid(fps_label) and fps_label.position == FPS_NEXT_TO_SLOTS:
        fps_label.position = FPS_DEFAULT
    _unwatch_slots()
    _restore_draw_text()
    _restore_ring()
    for ref in bound.values():
        var n = ref.get_ref()
        if is_instance_valid(n) and n.get_translation_domain() in [DOMAIN, CONTROLS, PLAIN]:
            n.set_translation_domain(&"")
            if n.is_inside_tree() and not n.is_queued_for_deletion():
                n.notification(NOTIFICATION_TRANSLATION_CHANGED)
    bound.clear()
    _refresh_map_styles()
    tile_styles.clear()
    for ref in fonts:
        var font = ref.get_ref()
        if is_instance_valid(font) and font.fallbacks.has(fallback):
            var rest = font.fallbacks.duplicate()
            rest.erase(fallback)
            font.fallbacks = rest
    TranslationServer.remove_domain(DOMAIN)
    TranslationServer.remove_domain(CONTROLS)
    TranslationServer.remove_domain(PLAIN)

# HUD hints are rebuilt every frame, while the camera wheel can repaint on
# an input event between frames. Keep its translated text until the wheel closes.
func _process(_delta: float) -> void:
    if not installed or not zh.active:
        return
    if is_instance_valid(slot_group) and is_instance_valid(slot_view):
        slot_applied = true
        slot_alpha = slot_view.modulate.a
        slot_group.self_modulate.a = slot_alpha
        slot_view.modulate.a = 1.0
    if is_instance_valid(hud) and hud.get("_tips") is PackedStringArray:
        var tips: PackedStringArray = hud.get("_tips")
        if not tips.is_empty():
            if tips != en_tips:
                en_tips = tips.duplicate()
                cn_tips = tips.duplicate()
                for i in en_tips.size():
                    cn_tips[i] = zh.hud_line(en_tips[i])
            if tips != cn_tips:
                hud.set("_tips", cn_tips.duplicate())
                drew_tips = true
    _update_ring()

# Keep a reversible snapshot of presentation fields for the current wheel only.
# Never replace items, IDs, callbacks, touch targets or input state.
func _watch_ring() -> void:
    if not is_instance_valid(radial):
        return
    for view in [radial, radial.get("_canvas")]:
        if is_instance_valid(view) and view.has_signal("visibility_changed") and not view.is_connected("visibility_changed", _ring_visibility):
            view.connect("visibility_changed", _ring_visibility)

func _ring_visibility() -> void:
    _sync_ring()
    _sync_ring.call_deferred()

func _sync_ring() -> void:
    if installed and zh.active:
        _update_ring()

func _update_ring() -> void:
    if not is_instance_valid(radial) or not radial.get("is_open") or not radial.get("items") is Array:
        if ring_heading or not ring_original.is_empty():
            _restore_ring()
        return
    var items: Array = radial.get("items")
    var title := str(radial.get("title"))
    var switched := not is_same(items, ring_items) or title != zh.local(ring_heading)
    if switched:
        _restore_ring()
        ring_items = items
        ring_heading = str(radial.get("title"))
        radial.set("title", zh.local(ring_heading))
    var refresh := switched
    for i in items.size():
        var entry = items[i]
        if not entry is Dictionary:
            continue
        for key in ["text", "hint"]:
            var source = entry.get(key)
            if source is String and zh.words.has(source):
                ring_original[2 * i + int(key == "hint")] = [entry, key, source]
                entry[key] = zh.words[source]
                refresh = true
    if refresh:
        _redraw_ring()

func _redraw_ring() -> void:
    if is_instance_valid(radial):
        var canvas = radial.get("_canvas")
        if is_instance_valid(canvas) and canvas is CanvasItem:
            canvas.queue_redraw()

func _restore_draw_text() -> void:
    if slot_applied and is_instance_valid(slot_group) and is_instance_valid(slot_view):
        slot_view.modulate.a = slot_alpha
        slot_applied = false
        slot_group.self_modulate.a = 1.0
    if drew_tips:
        if is_instance_valid(hud) and hud.get("_tips") == cn_tips:
            hud.set("_tips", en_tips.duplicate())
        drew_tips = false

func _restore_ring() -> void:
    if ring_heading and is_instance_valid(radial) and radial.get("title") == zh.local(ring_heading):
        radial.set("title", ring_heading)
    ring_heading = ""
    ring_items = []
    for entry in ring_original.values():
        if entry[0].get(entry[1]) == zh.local(entry[2]):
            entry[0][entry[1]] = entry[2]
    ring_original.clear()

# Leave the built-in English and physical-key search alone. The extra filter
# runs only when the query contains Chinese, including mixed queries like "油门 W".
func _connect_search(ref: WeakRef) -> void:
    var list = ref.get_ref()
    if not list or not list.get("search") is LineEdit or not list.get("filters") is Control:
        return
    var box: LineEdit = list.search
    if not box.text_changed.is_connected(_search_changed):
        box.text_changed.connect(_search_changed)
    for b in list.filters.get_children():
        if b is BaseButton and not b.pressed.is_connected(_filter_search):
            b.pressed.connect(_filter_search, CONNECT_DEFERRED)

func _search_changed(_text: String) -> void:
    _filter_search.call_deferred()

func _filter_search() -> void:
    if not installed or not zh.active or not is_instance_valid(search_list):
        return
    var list = search_list
    if not list.get("search") is LineEdit or not list.get("_groups") is Array or not list.get("_rows") is Dictionary:
        return
    var query: String = list.search.text.to_lower().strip_edges()
    if not _has_chinese(query):
        return
    var tab := "All"
    for b in list.filters.get_children():
        if b is Button and b.button_pressed:
            tab = b.text
    var found := false
    for group in list._groups:
        if not group is Array or group.size() < 4 or not group[0] is Control:
            continue
        var allowed: bool = tab == "All" or group[3].has(tab)
        var shown := false
        for key in group[2]:
            if not list._rows.has(key):
                continue
            var row = list._rows[key].row
            if not is_instance_valid(row):
                continue
            var label: String = list.bindings.label_of(key)
            var haystack := label + " " + zh.local(label) + " " + str(group[1]) + " " + zh.local(group[1])
            if key == &"rub":
                haystack += " 擦拭"
            if key == &"vehicle_accelerate" or label == "Accelerate":
                haystack += " 油门"
            for button in row.find_children("*", "Button", true, false):
                haystack += " " + button.text + " " + zh.local(button.text)
            haystack = haystack.to_lower()
            var hit := allowed
            for word in query.split(" ", false):
                if not word in haystack:
                    hit = false
                    break
            row.visible = hit
            shown = shown or hit
        group[0].visible = shown
        found = found or shown
    if list.get("_none") is Control:
        list._none.visible = not found
    if list.get("_head") is Control:
        list._head.visible = found

# The four stock inventory icons are drawn by the game. Add translated captions
# in the same draw pass so they follow HUD scaling and the native visibility timer.
var slot_view: Control
var names_script: Script
var slot_scale := 0.5
var plate := StyleBoxFlat.new()
var slot_cache := {}
var slot_group: CanvasGroup
var slot_alpha := 1.0
var slot_applied := false
var slot_original_index := -1

func _watch_slots() -> void:
    _unwatch_slots()
    if not is_instance_valid(hud) or not hud.get_script() or not hud.has_method("_slots_top"):
        return
    var constants: Dictionary = hud.get_script().get_script_constant_map()
    if constants.get("SLOTS") != 4 or not constants.get("NAMES") is Script:
        return
    var script: Script = constants.NAMES
    if not script.has_method("of") or not hud.get("_slots_view") is Control:
        return
    names_script = script
    slot_scale = constants.get("SLOT_SCALE", 0.5)
    if slot_scale <= 0:
        return
    slot_view = hud.get("_slots_view")
    plate.set_corner_radius_all(2)
    if slot_view.get_parent() == hud and hud is CanvasLayer and not is_instance_valid(slot_group):
        slot_original_index = slot_view.get_index()
        slot_group = CanvasGroup.new()
        slot_group.name = "ChineseSlotCaptions"
        slot_group.clear_margin = 1.0
        slot_group.fit_margin = 0.0
        hud.add_child(slot_group)
        hud.move_child(slot_group, slot_original_index)
        RenderingServer.canvas_item_set_parent(slot_view.get_canvas_item(), slot_group.get_canvas_item())
    slot_view.draw.connect(_draw_names)
    slot_view.queue_redraw()

func _unwatch_slots() -> void:
    if is_instance_valid(slot_view) and slot_view.draw.is_connected(_draw_names):
        slot_view.draw.disconnect(_draw_names)
        slot_view.queue_redraw()
    if is_instance_valid(slot_group) and not slot_group.is_queued_for_deletion():
        var layer := slot_group.get_parent()
        if is_instance_valid(slot_view) and slot_view.is_inside_tree() and slot_view.get_parent() == layer and layer is CanvasLayer:
            RenderingServer.canvas_item_set_parent(slot_view.get_canvas_item(), layer.get_canvas())
        slot_group.queue_free()
    slot_applied = false
    slot_group = null
    slot_view = null
    names_script = null
    slot_cache.clear()

func _draw_names() -> void:
    if not installed or not zh.active or not is_instance_valid(hud) or not is_instance_valid(slot_view):
        return
    var left = hud.get("_shown_for")
    if left == null or left <= 0 or not hud.get("slots") is Array:
        return
    var scale := slot_scale / 0.5
    var top := float(hud.call("_slots_top", slot_view))
    var font := ThemeDB.fallback_font
    var fs := maxi(10, roundi(12 * scale))
    for i in mini(4, hud.slots.size()):
        var item = hud.slots[i]
        if not is_instance_valid(item) or not item is Node:
            slot_cache.erase(i)
            continue
        if not slot_cache.has(i) or slot_cache[i][0] != item.get_instance_id():
            var source := str(names_script.call("of", item))
            var label := zh.local(source)
            slot_cache[i] = [item.get_instance_id(), label if label != source else ""]
        var title: String = slot_cache[i][1]
        if title.is_empty():
            continue
        var rect := Rect2(Vector2((5 + 88 * i) * scale, top + 37 * scale), Vector2(82, 17) * scale)
        var selected: bool = hud.get("selected") == i
        plate.bg_color = Color(0.075, 0.10, 0.13, 1.0)
        slot_view.draw_style_box(plate, rect)
        var tint := Color("ffce87") if selected else Color("f6f4ee")
        var y := rect.position.y + (rect.size.y - font.get_height(fs)) * 0.5 + font.get_ascent(fs)
        var x := rect.position.x + 1
        var fits := fs
        while fits > 9 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fits).x > rect.size.x - 2:
            fits -= 1
        slot_view.draw_string(font, Vector2(x, y), title, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 2, fits, tint)

# Map captions originally use pale text on a light tile. Keep the English
# title/description intact and give Chinese text enough contrast on that tile.
var tile_styles := {}
var map_searches := {}

func _style_map_label(label: Label) -> void:
    var old = label.get_theme_color("font_color") if label.has_theme_color_override("font_color") else null
    tile_styles[label.get_instance_id()] = [weakref(label), old]
    if zh.active:
        label.add_theme_color_override("font_color", Color("241f18"))

func _reset_tile(label: Label) -> void:
    var old = tile_styles[label.get_instance_id()][1]
    if old == null:
        label.remove_theme_color_override("font_color")
    else:
        label.add_theme_color_override("font_color", old)

func _refresh_map_styles() -> void:
    for key in tile_styles.keys():
        var n = tile_styles[key][0].get_ref()
        if is_instance_valid(n):
            if installed and zh.active:
                n.add_theme_color_override("font_color", Color("241f18"))
            else:
                _reset_tile(n)
    for link in map_searches.values():
        var page = link.get_ref()
        if is_instance_valid(page) and page.has_method("_filter"):
            page.call("_filter")
            if installed and zh.active:
                _map_query(page.search.text, link)

func _watch_map(link: WeakRef) -> void:
    var page = link.get_ref()
    if not is_instance_valid(page) or not page.get("search") is LineEdit or not page.get("_tiles") is Array:
        return
    var key: int = page.get_instance_id()
    if map_searches.has(key):
        return
    map_searches[key] = link
    page.tree_exiting.connect(func(): map_searches.erase(key), CONNECT_ONE_SHOT)
    page.search.text_changed.connect(_map_query.bind(link), CONNECT_DEFERRED)

func _map_query(query: String, link: WeakRef) -> void:
    var page = link.get_ref()
    if not installed or not zh.active or not is_instance_valid(page) or not _has_chinese(query):
        return
    var total := 0
    var count := 0
    for tile in page._tiles:
        if not is_instance_valid(tile) or not tile is Button:
            continue
        var raw: String = tile.tooltip_text
        var text := (raw + " " + zh.local(raw)).to_lower()
        var hit := true
        for word in query.strip_edges().to_lower().split(" ", false):
            if not word in text:
                hit = false
                break
        tile.visible = hit
        if hit:
            count += 1
        total += 1
    if page.get("count_label") is Label:
        page.count_label.text = str(count) + " of " + str(total)

func _has_chinese(text: String) -> bool:
    for i in text.length():
        var code := text.unicode_at(i)
        if code >= 0x3400 and code <= 0x9fff:
            return true
    return false

func _size_tooltip(ref: WeakRef) -> void:
    var label = ref.get_ref()
    if not is_instance_valid(label) or not label.is_inside_tree() or not zh.active or label.tr(label.text) == label.text:
        return
    var popup := label.get_parent() as PopupPanel
    if not popup or not popup.visible:
        return
    var viewport := get_viewport().get_visible_rect().size
    var body := StyleBoxFlat.new()
    body.bg_color = Color("111820f8")
    body.set_corner_radius_all(6)
    body.set_content_margin_all(11)
    body.border_color = Color("dab579")
    body.border_width_left = 3
    popup.add_theme_stylebox_override("panel", body)
    label.add_theme_color_override("font_color", Color("fff7df"))
    var max_width := minf(432.0, viewport.x - 50.0)
    var width := 0.0
    var font: Font = label.get_theme_font("font")
    var size: int = label.get_theme_font_size("font_size")
    for segment in label.tr(label.text).split("\n"):
        width = maxf(width, font.get_string_size(segment, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
    label.custom_minimum_size.x = clampf(ceilf(width) + 2, 40, max_width)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    popup.reset_size()
    var anchor: Control = popup.get_parent() as Control
    if not anchor or not popup.is_embedded():
        return
    var at := anchor.get_global_rect()
    var pos := Vector2(at.position.x, at.end.y + 6)
    if pos.y + popup.size.y > viewport.y - 8:
        pos.y = at.position.y - popup.size.y - 6
    pos.x = clampf(pos.x, 8, maxf(8, viewport.x - popup.size.x - 8))
    pos.y = clampf(pos.y, 8, maxf(8, viewport.y - popup.size.y - 8))
    popup.position = Vector2i(pos)

# The stock Road FPS 1.0.0 label would otherwise cover both the menu clock
# and the name of the first item. Never move a customized overlay.
const FPS_DEFAULT := Vector2(20, 16)
const FPS_NEXT_TO_SLOTS := Vector2(374, 16)
var fps_label: Label

func _place_fps() -> void:
    var fps = api.get_mod("road.fps")
    if not is_instance_valid(fps) or not fps.get("label") is Label:
        return
    var node: Label = fps.get("label")
    if node.get_parent() == fps and node.position == FPS_DEFAULT and node.text.begins_with("ROAD FPS"):
        fps_label = node
        node.position = FPS_NEXT_TO_SLOTS
