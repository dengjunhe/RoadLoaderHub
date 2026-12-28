extends CanvasLayer

class Reticle:
    extends Control

    func _draw() -> void:
        var center := size * 0.5
        for direction in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
            draw_line(center + direction * 5, center + direction * 13, Color("aa000000"), 4.0)
            draw_line(center + direction * 6, center + direction * 12, Color("fff6d8"), 2.0)
        draw_circle(center, 2.6, Color("aa000000"))
        draw_circle(center, 1.5, Color("ffffff"))

func _ready() -> void:
    layer = 117
    var mark := Reticle.new()
    mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(mark)
    mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mark.resized.connect(mark.queue_redraw)

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F5:
        visible = not visible
