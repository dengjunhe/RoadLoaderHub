extends CanvasLayer

var api
var label := Label.new()
var enabled := true
var elapsed := 0.0

func _ready() -> void:
    if not has_meta("road_api"):
        get_parent().note("Please update RoadLoader to 1.3.0+")
        set_process(false)
        return
    api = get_meta("road_api")
    layer = 110
    label.position = Vector2(20, 52)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_font_size_override("font_size", 17)
    label.add_theme_color_override("font_color", Color("86e5c7"))
    label.add_theme_constant_override("outline_size", 5)
    label.hide()
    add_child(label)
    api.world_entered.connect(on_world)
    api.world_exited.connect(label.hide)
    api.bind_key(KEY_MASK_ALT | KEY_P, toggle)

func on_world(_world: Node, _player: Node) -> void:
    api.log("世界已就绪，Alt+P 切换坐标")
    update_position()

func toggle() -> void:
    enabled = not enabled
    update_position()

func _process(delta: float) -> void:
    elapsed += delta
    if elapsed >= 0.2:
        elapsed = 0.0
        update_position()

func update_position() -> void:
    var player = api.get_player()
    label.visible = enabled and player is Node3D and api.is_playing()
    if label.visible:
        # 游戏会移动场景原点，这里显示场景坐标。
        var pos: Vector3 = player.global_position
        label.text = "X %.1f   Y %.1f   Z %.1f" % [pos.x, pos.y, pos.z]
