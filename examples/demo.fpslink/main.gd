extends Node

var api

func _ready() -> void:
    if not has_meta("road_api"):
        get_parent().note("Please update RoadLoader to 1.3.0+")
        return
    api = get_meta("road_api")
    api.mods_ready.connect(on_mods_ready)

func on_mods_ready() -> void:
    # 必需依赖在 mod.json 的 requires 里声明。
    if api.get_mod("road.fps") is CanvasLayer:
        api.bind_key(KEY_MASK_ALT | KEY_L, toggle_fps)
        api.log("帧率联动已就绪，按 Alt+L 切换显示")
    else:
        api.log("未找到兼容的 road.fps")

func toggle_fps() -> void:
    var fps = api.get_mod("road.fps")
    if fps is CanvasLayer:
        fps.visible = not fps.visible
        api.notify("帧率显示已开启" if fps.visible else "帧率显示已关闭")
