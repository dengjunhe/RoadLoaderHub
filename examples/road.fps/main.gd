extends CanvasLayer

var label := Label.new()
var elapsed := 0.0

func _ready() -> void:
    layer = 119
    label.position = Vector2(20, 16)
    label.add_theme_color_override("font_color", Color("a9ffda"))
    label.add_theme_constant_override("outline_size", 5)
    label.text = "ROAD FPS   /   F7"
    add_child(label)
    print("[road.fps] Ready")

func _process(delta: float) -> void:
    elapsed += delta
    if elapsed >= 0.4 and visible:
        label.text = "%d FPS   /   F7" % Engine.get_frames_per_second()
        elapsed = 0.0

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F7:
        visible = not visible
