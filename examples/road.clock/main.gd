extends CanvasLayer

var label := Label.new()
var next_update := 0

func _ready() -> void:
    layer = 118
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_color_override("font_color", Color("ffe0aa"))
    label.add_theme_constant_override("outline_size", 5)
    add_child(label)
    label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    label.offset_left = -235
    label.offset_right = -20
    label.offset_top = 16
    label.offset_bottom = 48
    update_clock()

func update_clock() -> void:
    label.text = Time.get_time_string_from_system(false) + "   /   F6"
    next_update = Time.get_ticks_msec() + 200

func _process(_delta: float) -> void:
    if visible and Time.get_ticks_msec() >= next_update:
        update_clock()

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F6:
        visible = not visible
        if visible:
            update_clock()
