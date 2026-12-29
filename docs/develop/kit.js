/* RoadLoader SDK 1. Plain script so the same generator also works offline via file://. */
'use strict';
globalThis.RoadSDK = (() => {
  const templates = [
    {key:'hello', name:'旅途问候', hotkey:'Alt+H', requires:[], about:'按 Alt+H 显示问候，重启后仍记得打过几次招呼。', test:'进入单机世界，按 Alt+H。再按一次，计数应加一。', code:`extends Node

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
`},
    {key:'position', name:'坐标面板', hotkey:'Alt+P', requires:[], about:'按 Alt+P 切换场景坐标。每 0.2 秒刷新一次，离开世界后隐藏。', test:'进入单机世界，走几步观察左上角的坐标，按 Alt+P 隐藏或显示。', code:`extends CanvasLayer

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
`},
    {key:'fpslink', name:'帧率联动', hotkey:'Alt+L', requires:['road.fps'], about:'按 Alt+L 切换帧率显示，需同时勾选内置的 road.fps。', test:'同时勾选 road.fps 和此插件。进入单机世界，按 Alt+L 切换帧率显示。', code:`extends Node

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
`}
  ]
  const reserved=/^(con|prn|aux|nul|com[0-9¹²³]|lpt[0-9¹²³]) *(\.|$)/i
  const clean=(s,n)=>typeof s==='string'&&s.length>0&&s.length<=n&&s===s.trim()&&!/[\x00-\x1f\x7f-\x9f\u200b-\u200f\u202a-\u202e\u2066-\u2069\ufeff\ud800-\udfff]/u.test(s)
  const utf8=new TextEncoder()
  function create(template,{id,author,name,version,code}){
    if(!templates.includes(template))throw Error('请先选择模板。')
    if(!clean(id,64)||!/^[a-z0-9][a-z0-9_-]*(\.[a-z0-9_-]+)*$/.test(id)||reserved.test(id))
      throw Error('ID 需以小写字母或数字开头，可使用点、下划线、短横线。请避开连续的点和系统保留名称。')
    if(id.startsWith('road.'))throw Error('road. 是项目保留前缀，请改用你自己的英文前缀。')
    if(!clean(name,60))throw Error('请填写 1 到 60 个字符的名称，两端不要留空。')
    if(!clean(author,48))throw Error('请填写 1 到 48 个字符的作者名，两端不要留空。')
    if(!clean(version,24)||!/^(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})$/.test(version))
      throw Error('版本应为三段数字，例如 1.0.0。每段最多六位，不加前导零。')
    if(typeof code!=='string'||!code.trim()||code.includes('\0')||utf8.encode(code).length>262144)
      throw Error('请填入有效的 main.gd。编辑器最多处理 256 KiB 的脚本。')
    const m={id,name,author,version,apiVersion:1,requires:[...template.requires]}
    return {'mod.json':JSON.stringify(m,null,2)+'\n','main.gd':code.replace(/^\ufeff/,'').replace(/\r\n?/g,'\n')}
  }
  // Two UTF-8 entries in a standard, stored ZIP. Entry names never come from user input.
  function crc32(data){
    let c=0xffffffff
    for(const byte of data){
      c^=byte
      for(let k=0;k<8;k++)c=(c>>>1)^((c&1)?0xedb88320:0)
    }
    return (c^0xffffffff)>>>0
  }
  function zip(files){
    const locals=[],directories=[]
    let offset=0,size=0
    for(const name of ['mod.json','main.gd']){
      const fn=utf8.encode(name), data=utf8.encode(files[name])
      const crc=crc32(data)
      function header(central){
        const len=central?46:30,bytes=new Uint8Array(len+fn.length),v=new DataView(bytes.buffer)
        const u16=(i,n)=>v.setUint16(i,n,true),u32=(i,n)=>v.setUint32(i,n,true)
        u32(0,central?0x02014b50:0x04034b50)
        if(central){u16(4,20);u32(42,offset)}
        const base=central?6:4
        u16(base,20);u16(base+2,0x0800);u16(base+8,((2026-1980)<<9)|33)
        u32(base+10,crc);u32(base+14,data.length);u32(base+18,data.length);u16(base+22,fn.length)
        bytes.set(fn,len)
        return bytes
      }
      const l=header(false),c=header(true)
      locals.push(l,data);directories.push(c)
      offset+=l.length+data.length;size+=c.length
    }
    const out=new Uint8Array(offset+size+22)
    let pos=0
    for(const b of [...locals,...directories]){out.set(b,pos);pos+=b.length}
    const end=new DataView(out.buffer,pos)
    end.setUint32(0,0x06054b50,true)
    end.setUint16(8,2,true);end.setUint16(10,2,true)
    end.setUint32(12,size,true);end.setUint32(16,offset,true)
    return out
  }
  return {templates,create,zip}
})()
