# M-ultiTool · original by M- · independent gameplay port for new-test
# 移植者：Dengjunhe
extends Node

const W := 936.0
const H := 588.0
const INK := Color("101c27")
const CARD := Color("192b38")
const SOFT := Color("233947")
const BORDER := Color("344f5d")
const TEXT := Color("f1f6f6")
const MUTED := Color("a9c1cb")
const SUN := Color("ffb36b")
const SEA := Color("77e0bd")
const ALERT := Color("ff9280")
const PANES := ["物品生成", "车辆养护", "性能调校", "自定义形状", "物体检查", "时间与飞行"]
const SUBS := ["SPAWN", "GARAGE", "TUNING", "SHAPES", "INSPECT", "WORLD"]
const GROUPS := {
    "TLD vehicles":"整车", "The Long Drive/Things":"杂物与摆件", "The Long Drive/Cans and barrels":"油桶与容器",
    "The Long Drive/Car care":"养护用品", "The Long Drive/Food":"食品", "The Long Drive/Lights":"照明与电器",
    "The Long Drive/Car parts":"车辆零件", "TLD vehicle parts":"Car01 零件", "The Long Drive/Weapons":"武器与工具",
    "The Long Drive/Trophies":"奖杯", "The Long Drive/Valuables":"贵重物品", "The Long Drive/Furniture":"家具",
    "The Long Drive/Creatures":"生物", "Objects":"基础物体", "Vehicles":"其他车辆", "Vehicle parts":"其他零件", "TLD":"建筑"
}
const TERMS := {
    "Wheelborg":"机械轮","Air freshener":"空气清新剂", "Air rifle pellets":"气枪弹", "Ball 5 kg":"球体", "Bar stool":"吧台凳",
    "Barrel 40 kg":"圆桶", "Bat ornament":"蝙蝠挂件", "Bin lid":"垃圾桶盖", "Binoculars":"望远镜",
    "Book":"书", "Box 20 kg":"箱子", "Boy figure":"男孩摆件", "Bread roll":"面包卷", "Bugrat":"虫鼠",
    "Cigarettes":"香烟", "Cigarettes 2":"香烟", "Clay jug":"陶罐", "Clock":"时钟", "Coffin":"棺材",
    "Crate 300 kg":"重型箱", "Crescent roll":"牛角面包", "Doggyandi doll":"玩偶", "Dumbbell":"哑铃",
    "Dunce cap":"尖帽", "Elephant":"大象", "Exhaust bow":"排气管弓", "Fez hubcap":"毡帽轮毂盖",
    "Fly swatter":"苍蝇拍", "Front frame":"前车架", "Glass":"玻璃杯", "Glove box":"手套箱",
    "Glove box 2":"手套箱", "Hand":"手", "Hat":"帽子", "Headlight":"前灯", "Hoer Fuchs trophy":"狐狸奖杯",
    "Hubcap":"轮毂盖", "Jimmy the dog":"小狗摆件", "Jizzonit":"清洁剂", "Katana":"武士刀",
    "Left sun visor":"左遮阳板", "Leg":"腿", "Lid":"盖子", "Lid 2":"盖子", "Linzer biscuit":"夹心饼干",
    "Long plank":"长木板", "Longicorn ornament":"天牛挂件", "Machine":"机器", "Machine pistol":"自动手枪",
    "Magazine":"杂志", "Metal bar":"金属杆", "Music box":"音乐盒", "Octopus":"章鱼", "Pallet":"托盘",
    "Plank 8 kg":"木板", "Rail":"金属轨", "Right sun visor":"右遮阳板", "Roof hatch":"车顶舱门",
    "Rubber woman":"橡胶人偶", "Saddle bag":"鞍包", "Sausage":"香肠", "Scapegoat ornament":"山羊挂件",
    "Scorpion":"蝎子", "Sled":"雪橇", "Small box 2 kg":"小箱子", "Soda siphon":"苏打水瓶",
    "Spirit level":"水平仪", "Square headlight":"方形前灯", "Stark trophy":"奖杯", "Sunglasses":"太阳镜",
    "Szopol69":"整件", "Szopol69 half left":"左半件", "Szopol69 half right":"右半件", "Tailgate":"尾门",
    "Tape measure":"卷尺", "Targonca":"叉车", "Toilet":"马桶", "Towing hook":"拖车钩", "Trunk":"后备箱",
    "Trunk lid":"后备箱盖", "Tumbleweed":"风滚草", "Turd":"粪便", "Turd ornament":"便便挂饰",
    "Utan Futo":"拖车", "Wine bottle holder":"酒瓶架", "Worker (munkás)":"工人", "WW2 compass":"老式指南针",
    "Car ornament":"汽车挂件", "Shotgun shells":"霰弹", "Machine pistol ammo":"自动手枪弹药",
    "Revolver ammo":"左轮手枪弹药", "Gin lamp":"酒瓶灯", "Pumpkin lamp":"南瓜灯", "Wooden chair":"木椅",
    "Football":"足球", "Fuel can":"汽油桶", "Diesel can":"柴油桶", "Oil can":"机油桶", "Beer":"啤酒",
    "Bucket":"水桶", "Bottle":"瓶子", "Barrel":"大桶", "Wire brush":"钢丝刷", "Sponge":"海绵",
    "Spray bottle":"喷壶", "Duster":"除尘掸", "Siphon hose":"虹吸管", "Screwdriver":"螺丝刀",
    "Metal detector":"金属探测器", "Old flashlight":"旧手电筒", "Gold":"黄金", "Fridge":"冰箱",
    "Bed":"床", "Broom":"扫帚", "Plank":"木板", "Box":"箱子", "Shovel":"铲子", "Air rifle":"气枪",
    "Mutant rabbit":"变异兔", "Old bicycle":"旧自行车", "Start house":"出生点房屋", "Revolver":"左轮手枪",
    "Crowbar":"撬棍", "Chocolate":"巧克力", "Bacon":"培根", "Wheel":"车轮", "TV":"电视机"
}
const TOKENS := {
    "front":"前","rear":"后","left":"左","right":"右","side":"侧","diesel":"柴油","petrol":"汽油",
    "headlight":"前灯","hubcap":"轮毂盖","sunroof":"天窗","sun visor":"遮阳板",
    "grille":"格栅","gauge":"仪表","rev counter":"转速表","trunk":"后备箱","lid":"盖","oil":"机油",
    "glove":"手套箱","brake":"制动","hook":"挂钩","basket":"车篮","partition":"隔板","frame":"车架",
    "compass":"指南针","part":"零件","tank":"箱","temperature":"温度","white":"白色",
    "car":"汽车", "bus":"客车", "bike":"摩托", "wheel":"车轮", "engine":"发动机", "battery":"电池",
    "tyre":"轮胎", "rim":"轮毂", "radio":"收音机", "lamp":"灯", "radiator":"散热器", "coolant":"冷却液",
    "fuel":"燃油", "mirror":"后视镜", "door":"车门", "seat":"座椅", "hood":"引擎盖", "bumper":"保险杠",
    "speedometer":"速度表", "number plate":"车牌", "shotgun":"霰弹枪", "ammo":"弹药", "chair":"椅子"
}
const PALETTE := ["ef774e","ffbf58","80d3b0","49b2d2","5576ca","b885c5","f0ece0","373f46"]
const PARAMS := [
    ["发动机输出",["engine_power","engine_force"],0.4,2.5],
    ["最高车速",["max_speed"],0.5,2.0],
    ["最大转角",["max_steer"],0.5,1.45],
    ["轮胎抓地力",["grip"],0.55,1.6],
    ["制动力",["brake_force"],0.55,2.0]
]
var world
var driver
var dev
var target
var aimed
var day
var tabs: Array = []
var tab := 0
var shown := false
var prior_mouse := 0
var paused_here := false
var canvas: CanvasLayer
var main_panel: Control
var body: Control
var status: Label
var context: Label
var colors: ColorPickerButton
var pick := Color("49b2d2")
var catalog := []
var category := ""
var keyword := ""
var listing: ItemList
var matches: Array = []
var counter: Label
var preview: Label
var journal: Array = []
var last_spawn := 0
var flying: WeakRef
var old_flight := true
var wire_root
var wire_owner: WeakRef
var debug_seconds := 0.0
var knobs := {}
var font := SystemFont.new()

func _ready() -> void:
    process_mode = PROCESS_MODE_ALWAYS
    font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","Segoe UI"])
    get_parent().note("M-ultiTool   |   Alt+M")
    var saves = get_node_or_null("/root/Saves")
    if saves: saves.connect("opening", on_load)

func play_world():
    var scene = get_tree().current_scene
    if not is_instance_valid(scene) or not scene.has_method("item_scenes") or scene.get("menu_mode") or not is_instance_valid(scene.get("player")):
        return null
    var net = get_node_or_null("/root/Net")
    if net and (net.is_online() or net.is_connected_session() or net.is_joining() or net.is_hosting()):
        return null
    return scene

func can_input() -> bool:
    var menu = get_node_or_null("/root/Menu")
    if get_tree().paused or (menu and menu.is_open()) or not is_instance_valid(play_world()):
        return false
    var focus = get_viewport().gui_get_focus_owner()
    return not (focus is LineEdit or focus is TextEdit) and not get_tree().root.has_meta("road_tool_dialog")

func _input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo: return
    var key:bool = event.keycode == KEY_M and event.alt_pressed and not event.ctrl_pressed
    if shown:
        if key or event.keycode == KEY_ESCAPE:
            get_viewport().set_input_as_handled()
            close_panel()
    elif key and can_input():
        get_viewport().set_input_as_handled()
        open_panel()

func on_load(_extra: Dictionary) -> void:
    end_session()

func _exit_tree() -> void:
    end_session()

func end_session() -> void:
    close_panel()
    exit_flight()
    hide_wire()
    journal.clear()
    catalog.clear()
    world=null
    driver=null
    dev=null
    target=null
    aimed=null
    day=null

func _process(dt:float) -> void:
    if driver != null or world != null or shown or flying or wire_owner or not catalog.is_empty():
        var active = play_world()
        if not is_instance_valid(active) or active != world or driver != active.player:
            end_session()
            return
        if shown:
            var menu = get_node_or_null("/root/Menu")
            if menu and menu.is_open(): close_panel()
        if flying and (not is_instance_valid(flying.get_ref()) or not dev.is_noclip(driver)):
            exit_flight()
        if wire_owner and not get_tree().paused:
            debug_seconds -= dt
            if debug_seconds <= 0.0 or not is_instance_valid(wire_owner.get_ref()): hide_wire()

func open_panel() -> void:
    if shown or not can_input(): return
    var menu = get_node_or_null("/root/Menu")
    if not menu or not is_instance_valid(menu.get("dev_tools")): return
    world=play_world()
    driver=world.player
    dev=menu.dev_tools
    day=world.get_node_or_null("DayNight")
    aimed=pick_item()
    target=pick_vehicle()
    if not is_instance_valid(canvas): build_ui()
    prior_mouse=Input.mouse_mode
    var core=get_node_or_null("/root/Core")
    if core:
        core.request_free_mouse(self)
        core.block_look(self,true)
        core.block_moving(self,true)
    get_tree().root.set_meta("road_tool_dialog",true)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    paused_here=not get_tree().paused
    if paused_here: get_tree().paused=true
    shown=true
    place()
    canvas.show()
    page(tab)

func close_panel() -> void:
    if not shown: return
    shown=false
    if is_instance_valid(canvas): canvas.hide()
    var tree=get_tree()
    if not tree: return
    if tree.root.has_meta("road_tool_dialog"): tree.root.remove_meta("road_tool_dialog")
    var core=get_node_or_null("/root/Core")
    if core:
        core.release_free_mouse(self)
        core.block_look(self,false)
        core.block_moving(self,false)
    var menu = get_node_or_null("/root/Menu")
    if not (menu and menu.is_open()):
        if paused_here: tree.paused=false
        Input.mouse_mode=prior_mouse
    if is_instance_valid(colors) and colors.is_inside_tree(): colors.get_popup().hide()
    paused_here=false

func place() -> void:
    var viewport_size:=get_viewport().get_visible_rect().size
    var ratio:=clampf(minf((viewport_size.x-24)/W,(viewport_size.y-24)/H),0.35,1.75)
    main_panel.scale=Vector2.ONE*ratio
    main_panel.position=((viewport_size-Vector2(W,H)*ratio)*0.5).round()


func skin(bg: Color, radius:=7, edge:=Color.TRANSPARENT) -> StyleBoxFlat:
    var result:=StyleBoxFlat.new()
    result.bg_color=bg
    result.set_corner_radius_all(radius)
    if edge.a>0:
        result.set_border_width_all(1)
        result.border_color=edge
    return result

func add(where:Control,node:Control,x:float,y:float,w:float,h:float):
    where.add_child(node)
    node.position=Vector2(x,y)
    node.size=Vector2(w,h)
    return node

func tile(host:Control,x:float,y:float,w:float,h:float,color:Color=CARD,radius:=8) -> Panel:
    var panel:=Panel.new()
    panel.add_theme_stylebox_override("panel",skin(color,radius))
    panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
    return add(host,panel,x,y,w,h)

func label(host:Control,text:String,x:float,y:float,w:float,h:float=30,px:int=15,tint:Color=TEXT) -> Label:
    var node:=Label.new()
    node.text=text
    node.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    node.clip_text=true
    node.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    node.add_theme_color_override("font_color",tint)
    node.add_theme_font_size_override("font_size",px)
    return add(host,node,x,y,w,h)

func button_theme(node:Button,bg:Color,fg:Color) -> void:
    node.add_theme_stylebox_override("normal",skin(bg))
    node.add_theme_stylebox_override("hover",skin(bg.lightened(0.10)))
    node.add_theme_stylebox_override("pressed",skin(bg.darkened(0.13)))
    node.add_theme_stylebox_override("focus",skin(Color.TRANSPARENT,7,SEA))
    node.add_theme_stylebox_override("disabled",skin(CARD))
    for state in ["font_color","font_pressed_color","font_hover_color","font_focus_color","font_hover_pressed_color"]:
        node.add_theme_color_override(state,fg)
    node.add_theme_color_override("font_disabled_color",MUTED)
    node.add_theme_font_size_override("font_size",15)
    node.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    node.clip_text=true

func action(host:Control,text:String,x:float,y:float,w:float,h:float,fn:Callable,accent:=false) -> Button:
    var b:=Button.new()
    b.text=text
    button_theme(b,SUN if accent else SOFT,INK if accent else TEXT)
    if fn.is_valid(): b.pressed.connect(fn)
    return add(host,b,x,y,w,h)

func hint(text:String,ok:=true) -> void:
    if not is_instance_valid(status): return
    status.text=text
    status.add_theme_color_override("font_color",SEA if ok else ALERT)

func build_ui() -> void:
    canvas=CanvasLayer.new()
    canvas.layer=116
    canvas.hide()
    add_child(canvas)
    var dim:=ColorRect.new()
    canvas.add_child(dim)
    dim.color=Color("060f19a6")
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dim.theme=Theme.new()
    dim.theme.default_font=font
    dim.theme.default_font_size=15
    dim.theme.set_color("font_color","Label",TEXT)
    main_panel=Panel.new()
    dim.add_child(main_panel)
    var plate:=skin(INK,16,BORDER)
    plate.shadow_color=Color("05091060")
    plate.shadow_size=26
    main_panel.add_theme_stylebox_override("panel",plate)
    main_panel.size=Vector2(W,H)
    get_viewport().size_changed.connect(place)
    tile(main_panel,24,27,6,38,SUN,3)
    label(main_panel,"M-ultiTool",42,17,142,34,24)
    label(main_panel,"ROADLOADER   /   TLD",43,49,145,20,11,SUN)
    tile(main_panel,188,21,1,548,BORDER,0)
    for i in PANES.size():
        var x:=action(main_panel,"0%d    %s"%[i+1,PANES[i]],16,101+i*54,156,43,page.bind(i))
        tabs.append(x)
    label(main_panel,"原作者：M-",24,495,150,26,14,MUTED)
    label(main_panel,"移植者：Dengjunhe",24,521,155,26,14,TEXT)
    label(main_panel,"v1.0.0     /     单机",24,549,150,20,12,SEA)
    context=label(main_panel,"",216,22,554,48,22)
    action(main_panel,"关闭    Esc",795,27,115,36,close_panel)
    body=add(main_panel,Control.new(),216,88,694,420)
    tile(main_panel,216,522,694,1,BORDER,0)
    status=label(main_panel,"",216,534,592,38,14,SEA)
    var key=label(main_panel,"Alt + M",806,534,104,38,15,SUN)
    key.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT

func page(which:int) -> void:
    if not shown or not is_instance_valid(world): return
    tab=which
    knobs.clear()
    for child in body.get_children():
        body.remove_child(child)
        child.queue_free()
    context.text=PANES[tab]+"    /    "+SUBS[tab]
    for i in tabs.size():
        button_theme(tabs[i],SUN if i==tab else INK,INK if i==tab else MUTED)
    match tab:
        0: spawn_view()
        1: garage_view()
        2: tuning_view()
        3: shape_view()
        4: inspect_view()
        5: world_view()


func dictionary_name(text:String) -> String:
    if text in TERMS: return TERMS[text]
    var words:=PackedStringArray()
    var lower:=text.to_lower().replace("rear-view","")
    for k in ["car","bike","bus"]:
        if lower.begins_with(k):
            words.append(TOKENS[k])
            lower=lower.substr(k.length())
    for k in TOKENS:
        if k in ["car","bike","bus"] or not k in lower: continue
        if k=="lamp" and "headlight" in lower: continue
        if k=="wheel" and "wheelborg" in lower: return "机械轮"
        words.append(TOKENS[k])
    return "".join(words)

func read_catalog() -> void:
    catalog.clear()
    for opt in dev.all_spawnables():
        if not opt is Dictionary or not opt.has_all(["category","label","what"]): continue
        var cat:=str(opt.category)
        var text:=str(opt.label)
        # Native road generators replace map infrastructure. Only list additive scenes.
        if cat=="TLD" and text!="Start house": continue
        var group:=str(GROUPS.get(cat,cat.get_file()))
        var title:=dictionary_name(text)
        var key:=(text+" "+title+" "+group+" "+cat).to_lower().replace(" ","")
        var shown_name:=text if title.is_empty() else title+"    /    "+text
        catalog.append({"label":text,"title":shown_name,"group":group,"category":cat,"index":key,"what":opt.what})
    catalog.sort_custom(func(a,b):return a.label.naturalnocasecmp_to(b.label)<0)

func select_menu(items:Array,x:int,y:int,w:int) -> OptionButton:
    var box:=OptionButton.new()
    box.fit_to_longest_item=false
    button_theme(box,SOFT,TEXT)
    for label_text in items: box.add_item("  "+str(label_text))
    var p:=box.get_popup()
    p.add_theme_font_override("font",font)
    p.add_theme_font_size_override("font_size",15)
    p.add_theme_stylebox_override("panel",skin(CARD,6,BORDER))
    p.add_theme_stylebox_override("hover",skin(SOFT))
    return add(body,box,x,y,w,40)

func spawn_view() -> void:
    read_catalog()
    var options:=["全部分类"]
    var keys:=[""]
    for key in GROUPS:
        if catalog.any(func(row):return row.category==key):
            options.append(GROUPS[key])
            keys.append(key)
    var box=select_menu(options,0,0,176)
    box.select(maxi(0,keys.find(category)))
    box.item_selected.connect(func(i):category=keys[i]; refresh_list())
    var search:=LineEdit.new()
    search.placeholder_text="搜索中文、英文或型号，如  足球  /  Car 02"
    search.text=keyword
    search.clear_button_enabled=true
    var normal:=skin(CARD,7,BORDER)
    normal.content_margin_left=14
    var focused:=skin(CARD,7,SEA)
    focused.content_margin_left=14
    search.add_theme_stylebox_override("normal",normal)
    search.add_theme_stylebox_override("focus",focused)
    search.add_theme_color_override("font_color",TEXT)
    search.add_theme_color_override("font_placeholder_color",MUTED)
    search.text_changed.connect(func(s):keyword=s; refresh_list())
    search.text_submitted.connect(func(_s):spawn_selected())
    add(body,search,188,0,506,40)
    listing=ItemList.new()
    listing.auto_height=false
    listing.allow_reselect=true
    listing.add_theme_color_override("font_color",TEXT)
    listing.add_theme_color_override("font_selected_color",INK)
    listing.add_theme_stylebox_override("panel",skin(CARD))
    listing.add_theme_stylebox_override("selected",skin(SEA,5))
    listing.add_theme_stylebox_override("selected_focus",skin(SEA,5))
    listing.add_theme_stylebox_override("focus",skin(Color.TRANSPARENT,8,BORDER))
    listing.add_theme_stylebox_override("hovered",skin(SOFT))
    listing.add_theme_constant_override("v_separation",9)
    listing.add_theme_constant_override("line_separation",6)
    listing.item_selected.connect(show_row)
    listing.item_activated.connect(func(i):listing.select(i); spawn_selected())
    add(body,listing,0,56,456,364)
    tile(body,470,56,224,364)
    counter=label(body,"",488,72,188,28,13,SEA)
    preview=label(body,"",488,108,188,96,16,TEXT)
    preview.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    preview.vertical_alignment=VERTICAL_ALIGNMENT_TOP
    label(body,"单击选择，双击生成",488,214,194,26,14,MUTED)
    label(body,"大型物体会寻找附近空地",488,240,194,26,14,MUTED)
    action(body,"生成到附近",488,293,188,47,spawn_selected,true)
    action(body,"撤销上次生成",488,353,188,45,undo_spawn)
    refresh_list()
    hint("仅在单机生效。生成和改装前建议另存一份进度。")

func refresh_list() -> void:
    listing.clear()
    matches.clear()
    var key:=keyword.strip_edges().to_lower().replace(" ","")
    for row in catalog:
        if not category.is_empty() and row.category!=category: continue
        if not key.is_empty() and not key in row.index: continue
        if not key.is_empty() and row.label.to_lower().replace(" ","")==key: matches.push_front(row)
        else: matches.append(row)
    for row in matches:
        var i:=listing.add_item("   "+row.title)
        listing.set_item_tooltip(i,row.group+"  /  "+row.label)
    counter.text="匹配  %d   /   %d"%[matches.size(),catalog.size()]
    if matches.is_empty():
        preview.text="没有匹配项目\n换个关键词试试"
        return
    listing.select(0)
    listing.ensure_current_is_visible()
    show_row(0)

func show_row(i:int) -> void:
    if i>=0 and i<matches.size(): preview.text=matches[i].group+"\n"+matches[i].label

func spawn_selected() -> void:
    if not shown: return
    var selection=listing.get_selected_items()
    if selection.is_empty(): hint("先选择一个项目",false); return
    spawn_entry(matches[selection[0]])

func is_car(n) -> bool:
    return is_instance_valid(n) and n is RigidBody3D and n.is_inside_tree() and (n.is_in_group("vehicle") or n.is_in_group("tld_cars"))

func ordinary(n) -> bool:
    return is_car(n) and not n.has_meta("road_traffic") and not n.is_queued_for_deletion()

func body_of(n):
    while is_instance_valid(n) and n!=world:
        if n is RigidBody3D: return n
        n=n.get_parent()
    return null

func hand():
    var inv=driver.get_node_or_null("Interactor")
    return inv.get("held") if inv else null

func aim_hit() -> Dictionary:
    var ray=driver.aim_ray()
    var skip:Array[RID]=[driver.get_rid()]
    var q=PhysicsRayQueryParameters3D.create(ray[0],ray[0]+ray[1]*14.0,0xffffffff,skip)
    return world.get_world_3d().direct_space_state.intersect_ray(q)

func pick_item():
    var n=hand()
    if not is_instance_valid(n): n=body_of(aim_hit().get("collider"))
    return n if n is RigidBody3D and not is_car(n) else null

func pick_vehicle():
    var seat=driver.get("seat")
    if is_instance_valid(seat):
        var car=body_of(seat)
        if ordinary(car): return car
    var direct=body_of(aim_hit().get("collider"))
    if ordinary(direct): return direct
    var best:=27.0
    var result=null
    for v in get_tree().get_nodes_in_group("vehicle"):
        if not ordinary(v) or not world.is_ancestor_of(v): continue
        var d:float=driver.global_position.distance_to(v.global_position)
        if d>18.0: continue
        if not v.has_method("condition_state"): d+=8.0
        if d<best:
            best=d
            result=v
    return result

func spot(row:Dictionary):
    var vehicle:bool=row.category in ["Vehicles","TLD vehicles"]
    var building:bool=row.category=="TLD"
    var big:bool=row.label.to_lower().begins_with("bus")
    var tiny:bool=not vehicle and not building
    var reach:=2.25 if tiny else (34.0 if building else (15.0 if big else 8.5))
    var aim=driver.aim_ray()
    var face:=Vector3(aim[1].x,0,aim[1].z).normalized()
    if face.length_squared()<0.9: face=Vector3.FORWARD
    var box:=BoxShape3D.new()
    if building: box.size=Vector3(26,10,26)
    elif big: box.size=Vector3(3.7,4.0,18)
    elif vehicle: box.size=Vector3(3.2,2.7,6.4)
    else: box.size=Vector3.ONE*float(row.get("size",0.65))
    var space=world.get_world_3d().direct_space_state
    var skip:Array[RID]=[driver.get_rid()]
    for angle in [0.0,0.42,-0.42,0.92,-0.92,1.6,-1.6,2.25,-2.25,PI]:
        var look:=face.rotated(Vector3.UP,angle)
        var at:Vector3=driver.global_position+look*reach
        var q:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*(1.6 if tiny else 6.5),at-Vector3.UP*12,1,skip)
        var hit:Dictionary=space.intersect_ray(q)
        if hit.is_empty() or hit.normal.y<0.87: continue
        if absf(hit.position.y-driver.global_position.y)>3.2: continue
        if not tiny and not (world.terrain.is_ancestor_of(hit.collider) or world.road.is_ancestor_of(hit.collider) or (world.get_node_or_null("HouseRoad") and world.get_node("HouseRoad").is_ancestor_of(hit.collider))): continue
        var check:=PhysicsShapeQueryParameters3D.new()
        check.shape=box
        var pose:=Basis.looking_at(face)
        check.transform=Transform3D(pose,hit.position+Vector3.UP*(box.size.y*0.5+0.42))
        if not space.intersect_shape(check,1).is_empty(): continue
        var height:=minf(1.6,box.size.y*0.5+0.45) if tiny else (0.05 if building else 1.0)
        var center:Vector3=hit.position+Vector3.UP*height
        var blocked:=false
        for rec in journal:
            var obj=rec.ref.get_ref()
            if is_instance_valid(obj) and obj.is_inside_tree() and obj.global_position.distance_to(center)<maxf(minf(box.size.z*0.9,18.0),0.65):
                blocked=true
                break
        if not blocked: return Transform3D(pose,center)
    return null

func spawn_entry(row:Dictionary):
    if not shown or not is_instance_valid(play_world()): return null
    if Time.get_ticks_msec()-last_spawn<250: return null
    var xf=spot(row)
    if xf==null: hint("没有安全的生成位置，请到空旷地面再试",false); return null
    last_spawn=Time.get_ticks_msec()
    var obj=dev.spawn_at(row.what,xf,false)
    if not is_instance_valid(obj) or not obj.is_inside_tree():
        hint("这个项目未能生成",false)
        return null
    journal.append({"ref":weakref(obj),"label":row.label,"initial":obj.global_position})
    if journal.size()>30: journal.pop_front()
    if ordinary(obj): target=obj
    elif obj is RigidBody3D: aimed=obj
    var diff:Vector3=obj.global_position-driver.global_position
    var look=driver.aim_ray()[1]
    var where:="前方" if diff.dot(look)>0 else "身后"
    hint("已生成  %s    ·    %s约 %.1f 米"%[row.label,where,diff.length()])
    return obj

func undo_spawn() -> void:
    while not journal.is_empty():
        var rec=journal.back()
        var obj=rec.ref.get_ref()
        if not is_instance_valid(obj) or not obj.is_inside_tree() or obj.is_queued_for_deletion():
            journal.pop_back()
            continue
        if hand()==obj or obj.has_meta("road_attached") or obj.global_position.distance_to(rec.initial)>4.0:
            hint("已移动、拿起或固定的物品无法撤销",false)
            return
        var attachment=get_parent().mods.get("road.attach-everything")
        if is_instance_valid(attachment) and attachment.get("links") is Array:
            for link in attachment.links:
                if is_instance_valid(link.target) and (link.target==obj or obj.is_ancestor_of(link.target)):
                    hint("请先解除物体上的固定物",false)
                    return
        var pax=obj.get("occupants")
        if pax is Array and pax.any(func(n):return is_instance_valid(n)):
            hint("有人乘坐，不能撤销这辆车",false)
            return
        if is_car(obj) and driver.get("seat") and body_of(driver.seat)==obj:
            hint("请先下车",false)
            return
        if obj.get_parent()!=world and not obj.is_in_group("thing") and not obj.is_in_group("alapok_spawned"):
            hint("物品已被其他对象接管，无法撤销",false)
            return
        if obj==target: target=null
        if obj==aimed: aimed=null
        obj.queue_free()
        journal.pop_back()
        hint("已撤销  "+rec.label)
        return
    hint("没有可撤销的生成记录",false)


func vehicle_header() -> bool:
    if not ordinary(target):
        label(body,"没有找到附近的车辆",0,86,680,44,23,SUN)
        label(body,"请靠近车辆或坐进车内，再按 Alt+M 打开工具箱。",0,144,690,35,17,MUTED)
        hint("搜索范围为 18 米，不会修改临时车流。")
        return false
    tile(body,0,0,694,55)
    label(body,"当前车辆",16,8,100,38,16,SEA)
    var options:=[str(target.name)]
    var cars:=[target]
    for v in get_tree().get_nodes_in_group("vehicle"):
        if v==target or not ordinary(v) or not world.is_ancestor_of(v): continue
        if v.global_position.distance_to(driver.global_position)>18.0: continue
        options.append(str(v.name))
        cars.append(v)
    var picker:=select_menu(options,118,8,375)
    picker.item_selected.connect(func(i):
        if i>=0 and i<cars.size() and ordinary(cars[i]):
            target=cars[i]
            page(tab)
    )
    var d:float=target.global_position.distance_to(driver.global_position)
    label(body,"距离  %.1f m"%d,534,9,154,37,15,MUTED)
    return true

func palette(y:int) -> void:
    colors=ColorPickerButton.new()
    colors.color=pick
    colors.edit_alpha=false
    colors.tooltip_text="选择自定义颜色"
    colors.color_changed.connect(func(clr):pick=clr)
    add(body,colors,524,y,150,38)
    for i in PALETTE.size():
        var color:=Color(PALETTE[i])
        var b=action(body,"",18+i*60,y,48,38,choose_color.bind(color))
        button_theme(b,color,INK)
        b.tooltip_text="#"+str(PALETTE[i])

func choose_color(value:Color) -> void:
    pick=value
    if is_instance_valid(colors): colors.color=pick

var fill_size:=0
func garage_view() -> void:
    if not vehicle_header(): return
    tile(body,0,69,694,146)
    label(body,"车身与零件",18,82,150,30,17)
    var level=select_menu(["车况  ·  崭新","车况  ·  使用过","车况  ·  磨损","车况  ·  老旧"],182,76,241)
    level.tooltip_text="选择车况后，点击下方按钮确认修改"
    label(body,"最右侧可自选颜色",503,82,186,29,14,MUTED)
    palette(123)
    label(body,"先翻新锈蚀表面，再喷涂可上色的部件。",18,173,440,31,14,MUTED)
    action(body,"整车喷漆",524,169,150,36,paint_vehicle,true)
    tile(body,0,229,694,120)
    label(body,"油液补给",18,237,220,31,17)
    var sizes=select_menu(["单项  ·  加满","单项  ·  0.5 L","单项  ·  1 L","单项  ·  5 L"],473,234,202)
    sizes.select(fill_size)
    sizes.item_selected.connect(func(i):fill_size=i)
    var types:=["fuel","oil","coolant"]
    var fills:=["燃油","机油","冷却液"]
    var data=levels()
    for i in types.size():
        var key=types[i]
        var slot=data.get(key)
        var text=fills[i]+"   "+("%.1f / %.1f L"%[slot[4],slot[5]] if slot else "不可用")
        var b=action(body,text,18+222*i,281,210,46,top_up.bind(key))
        b.disabled=not slot
    var apply_level=action(body,"翻新整车",0,366,217,50,func():condition(level.selected),true)
    level.item_selected.connect(func(i):apply_level.text=["翻新整车","设为使用过","设为磨损","设为老旧"][i])
    action(body,"一键补满",237,366,218,50,top_up.bind("all"))
    action(body,"扶正车辆",475,366,219,50,upright)
    hint("按车辆油箱、发动机和散热器的实际容量补充。")

func levels() -> Dictionary:
    var result:={}
    if not ordinary(target) or not target.has_method("fillers"): return result
    for row in target.fillers():
        if row is Array and row.size()>=6 and row[0] in ["fuel","oil","coolant"] and row[0] in target and float(row[5])>0:
            result[row[0]]=row
    return result

func top_up(which:String) -> void:
    var amount:=0.0
    var data=levels()
    for key in data:
        if key!=which and which!="all": continue
        var row=data[key]
        var delta:=maxf(0.0,float(row[5])-float(row[4]))
        if delta<0.0001: continue
        if not target.has_method("fill_at"): continue
        if which!="all" and fill_size>0: delta=minf(delta,[0.0,0.5,1.0,5.0][fill_size])
        var kind:String="water" if key=="coolant" else key
        if key=="fuel":
            var diesel:bool=target.diesel_engine() if target.has_method("diesel_engine") else bool(target.get("_burns_diesel"))
            if diesel: kind="diesel"
        amount+=maxf(0.0,target.fill_at(key,kind,delta))
    page(1)
    if data.is_empty(): hint("此车型没有可用的油液接口",false)
    elif amount<0.01: hint("已满或当前部件无法补充")
    else: hint("已按车型补充 %.1f 升，保留原有液体"%amount)

func condition(level:int) -> void:
    if not ordinary(target) or not target.has_method("condition_state") or not target.has_method("set_condition"):
        hint("此车型暂不支持车况修改",false)
        return
    var state=target.condition_state()
    var count:=0
    for key in state:
        var a=state[key]
        if not (a is Array or a is PackedInt32Array or a is PackedByteArray): continue
        var values=a.duplicate()
        for k in values.size(): values[k]=clampi(level,0,3)
        target.set_condition(key,values)
        count+=1
    hint("已更新 %d 组零件的车况"%count if count else "没有可处理的零件",count>0)

func paint_vehicle() -> void:
    if not ordinary(target) or not target.has_method("can_paint") or not target.has_method("condition_state") or not target.has_method("spray_paint"):
        hint("此车型暂不支持喷涂",false)
        return
    var count:=0
    for piece in target.condition_state():
        if target.can_paint(piece):
            target.spray_paint(piece,pick,1.0)
            count+=1
    hint("已喷涂 %d 组部件   ·   #%s"%[count,pick.to_html(false)] if count else "当前表面不能喷涂，请先翻新",count>0)

func upright() -> void:
    if not ordinary(target) or not target.has_method("flip_upright"): hint("此车型不支持扶正",false); return
    if target.linear_velocity.length()>3.0: hint("请先停车再扶正",false); return
    target.flip_upright()
    hint("已扶正车辆")

func knob(title:String,id:String,y:int,lo:float,hi:float,step:float,value:float,suffix:String="×") -> HSlider:
    var slider:=HSlider.new()
    slider.min_value=lo
    slider.max_value=hi
    slider.step=step
    slider.value=value
    for style in ["slider","grabber_area","grabber_area_highlight"]:
        var bar:=skin(BORDER if style=="slider" else (SEA if style=="grabber_area" else SUN),3)
        bar.content_margin_top=3
        bar.content_margin_bottom=3
        slider.add_theme_stylebox_override(style,bar)
    label(body,title,18,y,178,37,15,TEXT)
    var out=label(body,"%.2f %s"%[slider.value,suffix],545,y,128,37,15,SUN)
    out.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    slider.value_changed.connect(func(v):out.text="%.2f %s"%[v,suffix])
    add(body,slider,202,y,323,37)
    knobs[id]=slider
    return slider

func tuning_view() -> void:
    if not vehicle_header(): return
    tile(body,0,69,694,280)
    var stock=target.get_meta("road_multitool_base",{})
    for i in PARAMS.size():
        var p=PARAMS[i]
        var multiplier:=1.0
        var found:=false
        for prop in p[1]:
            if not prop in target or float(target.get(prop))<=0: continue
            found=true
            if stock.has(prop) and stock[prop]>0: multiplier=float(target.get(prop))/stock[prop]
            break
        var slider=knob(p[0],p[1][0],80+i*53,p[2],p[3],0.05,multiplier)
        slider.editable=found
    action(body,"恢复初始参数",0,365,208,50,tune.bind(true))
    action(body,"应用调校",460,365,234,50,tune.bind(false),true)
    hint("倍率以车辆首次调校时的数值为准，不会叠加。仅当前车辆有效。")

func tune(reset:bool) -> void:
    if not ordinary(target): return
    var stock:Dictionary=target.get_meta("road_multitool_base",{})
    for p in PARAMS:
        var v=1.0 if reset else knobs[p[1][0]].value
        for prop in p[1]:
            if not prop in target or float(target.get(prop))<=0: continue
            if not stock.has(prop): stock[prop]=float(target.get(prop))
            target.set(prop,stock[prop]*v)
    target.set_meta("road_multitool_base",stock)
    page(2)
    hint("已恢复初始参数" if reset else "调校已应用到 "+str(target.name))

var shape_type:=0
func shape_view() -> void:
    tile(body,0,0,694,279)
    label(body,"基础形状",18,18,156,40,17)
    var options:=select_menu(["立方体","球体","圆柱体"],202,18,325)
    options.select(shape_type)
    options.item_selected.connect(func(i):shape_type=i)
    knob("边长 / 直径","size",79,0.15,2.4,0.05,0.65,"m")
    knob("质量","mass",134,0.25,120.0,0.25,5.0,"kg")
    palette(211)
    label(body,"高度与直径相同，使用游戏自带物理材质。",0,293,688,37,15,MUTED)
    action(body,"撤销上次生成",0,365,208,50,undo_spawn)
    action(body,"生成形状",460,365,234,50,make_shape,true)
    hint("颜色会和车辆喷漆页面同步。")

func make_shape():
    var d:float=knobs["size"].value
    var kind:String=["box","sphere","cylinder"][shape_type]
    var what:={"scene":"res://addons/alapok_menu/dev_prop.tscn","data":{"kind":kind,"size":Vector3.ONE*d,"mass":knobs.mass.value,"color":pick}}
    return spawn_entry({"what":what,"label":["立方体","球体","圆柱体"][shape_type],"category":"Objects","size":d})


func inspect_view() -> void:
    if not is_instance_valid(aimed) or aimed.is_queued_for_deletion() or aimed.has_meta("road_traffic"):
        label(body,"没有选中物品",0,63,690,43,24,SUN)
        label(body,"拿起或瞄准一件物品，再打开工具箱。",0,122,690,36,17,MUTED)
        label(body,"可修改质量和大小，并查看物品的碰撞轮廓。",0,162,690,35,16,MUTED)
        if ordinary(target): action(body,"显示附近车辆碰撞轮廓",0,288,265,50,wire.bind(target))
        hint("选中顺序为手持物品、视线内的物品。")
        return
    tile(body,0,0,694,113)
    label(body,str(aimed.name),18,9,650,30,17,SEA)
    label(body,"质量  %.2f kg     /     速度  %.2f m/s     /     碰撞层  %d"%[aimed.mass,aimed.linear_velocity.length(),aimed.collision_layer],18,42,653,28,15)
    label(body,str(aimed.get_path()),18,74,653,25,13,MUTED)
    tile(body,0,126,694,150)
    knob("质量","mass",145,0.05,maxf(100.0,aimed.mass),0.05,aimed.mass,"kg")
    knob("整体大小","scale",208,0.3,2.5,0.05,aimed.get_meta("road_tool_scale",1.0))
    var frozen:bool=aimed.has_meta("road_attached")
    action(body,"显示碰撞轮廓",0,363,198,51,wire.bind(aimed))
    action(body,"恢复",215,363,134,51,resize_item.bind(true)).disabled=frozen
    action(body,"应用修改",460,363,234,51,resize_item.bind(false),true).disabled=frozen
    label(body,"缩放会同步改变物品模型与碰撞形状。",0,288,678,37,15,MUTED)
    hint("请先解除固定再调整" if frozen else "物体调节仅在本次游戏生效。碰撞轮廓显示 15 秒。",not frozen)

func resize_item(reset:bool) -> void:
    var obj=aimed
    if not is_instance_valid(obj) or is_car(obj) or obj.has_meta("road_attached"): return
    if not obj.has_meta("road_tool_mass"): obj.set_meta("road_tool_mass",obj.mass)
    var factor:float=1.0 if reset else knobs.scale.value
    var ratio:float=factor/float(obj.get_meta("road_tool_scale",1.0))
    hide_wire()
    # Scale immediate children, never the rigid-body basis. Keep collision and visuals together.
    for n in obj.get_children():
        if n is Node3D and not n is PhysicsBody3D and not n.top_level:
            n.position*=ratio
            n.scale*=ratio
    obj.set_meta("road_tool_scale",factor)
    obj.mass=float(obj.get_meta("road_tool_mass")) if reset else knobs.mass.value
    obj.sleeping=false
    page(4)
    hint("已恢复物品参数" if reset else "已调整物品大小和质量")

func hide_wire() -> void:
    if is_instance_valid(wire_root): wire_root.queue_free()
    wire_root=null
    wire_owner=null

func wire(obj) -> void:
    hide_wire()
    if not is_instance_valid(obj): return
    var mat:=StandardMaterial3D.new()
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color=SEA
    mat.no_depth_test=true
    mat.render_priority=2
    wire_root=Node3D.new()
    obj.add_child(wire_root)
    var count:=0
    for col in obj.find_children("*","CollisionShape3D",true,false):
        if not col.shape or col.disabled or count>=80: continue
        var node:=MeshInstance3D.new()
        node.mesh=col.shape.get_debug_mesh()
        node.material_override=mat
        node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        wire_root.add_child(node)
        node.global_transform=col.global_transform
        count+=1
    if count==0:
        hide_wire()
        hint("没有可显示的碰撞形状",false)
        return
    wire_owner=weakref(obj)
    debug_seconds=15.0
    close_panel()

func world_view() -> void:
    tile(body,0,0,694,223)
    if is_instance_valid(day):
        var now:=int(day.hour()*60.0)%1440
        label(body,"当地时间     %02d:%02d"%[now/60,now%60],18,15,440,34,18,SEA)
        action(body,"继续时间" if day.frozen else "暂停时间",511,12,164,40,toggle_day)
        for i in 4:
            action(body,["清晨  06:00","正午  12:00","日落  19:00","午夜  00:00"][i],18+167*i,75,155,43,clock_to.bind([6.0,12.0,19.0,0.0][i]))
        var timebar=knob("自定义小时","hour",152,0.0,23.75,0.25,fposmod(day.hour(),24.0),"h")
        timebar.size.x=255
        body.get_child(timebar.get_index()-1).position.x=456
        action(body,"设置",604,152,69,37,custom_time)
    else: label(body,"当前地图没有昼夜系统",20,32,630,40,17,MUTED)
    tile(body,0,241,694,171)
    label(body,"自由飞行",18,260,372,34,18)
    label(body,"移动使用游戏按键。关闭前请靠近地面。",18,302,654,30,15,MUTED)
    label(body,"在车内、手持物品时请先下车并放下物品。",18,336,650,30,15,MUTED)
    action(body,"结束飞行" if flying else "开始飞行",512,255,162,46,toggle_flight,true)
    hint("飞行仅当前单机世界有效，切换存档会结束。")

func custom_time() -> void:
    clock_to(knobs.hour.value)

func clock_to(hour:float) -> void:
    if not is_instance_valid(day): return
    var v:=fposmod(hour,24.0)
    day.minutes=(v-6.0)/0.7 if v>=6.0 and v<=20.0 else 20.0+fposmod(v-20.0,24.0)*0.6
    page(5)
    hint("时间已更新")

func toggle_day() -> void:
    if not is_instance_valid(day): return
    day.frozen=not day.frozen
    page(5)
    hint("时间已暂停" if day.frozen else "时间继续流动")

func toggle_flight() -> void:
    if flying:
        exit_flight()
        page(5)
        return
    if not is_instance_valid(play_world()) or not driver.has_method("set_noclip") or not "noclip_needs_dev_mode" in driver or driver.get("seat") or hand() or dev.is_noclip(driver):
        hint("请先回到普通步行状态并放下手中物品",false)
        return
    old_flight=driver.noclip_needs_dev_mode
    flying=weakref(driver)
    driver.noclip_needs_dev_mode=false
    driver.set_noclip(true)
    close_panel()

func exit_flight() -> void:
    if not flying: return
    var player=flying.get_ref()
    if is_instance_valid(player):
        if player.is_inside_tree(): player.set_noclip(false)
        player.noclip_needs_dev_mode=old_flight
    flying=null
