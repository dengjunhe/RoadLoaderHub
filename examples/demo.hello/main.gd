extends Node

var api
var count := 0

func _ready() -> void:
    if not has_meta("road_api"):
        get_parent().note("Please update RoadLoader to 1.3.0+")
        return
    api = get_meta("road_api")
    var saved = api.read_config({"count": 0})
    var value = saved.get("count")
    if typeof(value) in [TYPE_INT, TYPE_FLOAT]:
        count = clampi(int(value), 0, 999999)
    if api.bind_key(KEY_MASK_ALT | KEY_H, greet):
        api.log("已就绪，请在单机世界按 Alt+H")

func greet() -> void:
    count += 1
    # 试着把这里的问候语改成自己的话。
    api.notify("旅途愉快！这是第 %d 次打招呼。" % count)
    if not api.save_config({"count": count}):
        api.log("本次计数只在本局保留")
