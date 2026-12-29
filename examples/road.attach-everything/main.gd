# Gameplay port of Kuri's Attach EVERYTHING · RoadLoader / The Long Drive new-test
# 移植者：Dengjunhe
extends Node

const KEY := "road.attach-everything/v1"
const ATTACHED_LAYER := 1 << 27
const MAX_LINKS := 256
const MAX_RANGE := 8.0
var links: Array = []
var waiting: Array = []
var saved_world: WeakRef
var retry := 0.0
var retry_left := 0.0
var busy := false
var generation := 0

func _ready() -> void:
    process_priority = 50
    process_physics_priority = 50
    var saves = get_node_or_null("/root/Saves")
    if saves:
        saves.connect("collecting", _collect)
        saves.connect("opening", _opening)
        saves.connect("restoring", _restore)
    get_parent().note("Attach EVERYTHING   |   Alt+K  /  Alt+Shift+K")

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

var notice: Label
var notice_time := 0.0

func toast(text: String) -> void:
    if not is_instance_valid(notice):
        var layer := CanvasLayer.new()
        layer.layer = 115
        add_child(layer)
        notice = Label.new()
        var font := SystemFont.new()
        font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","Segoe UI"])
        notice.add_theme_font_override("font",font)
        notice.add_theme_font_size_override("font_size",17)
        notice.add_theme_color_override("font_color", Color("80edcd"))
        notice.add_theme_constant_override("outline_size",6)
        notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
        layer.add_child(notice)
        notice.set_anchors_preset(Control.PRESET_CENTER_TOP)
    notice.text = text
    notice.offset_top = 89
    notice.offset_bottom = 125
    notice.offset_left = -370
    notice.offset_right = 370
    notice.show()
    notice_time = 3.2
    get_parent().note("Attach | "+text)

func _input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo or not event.alt_pressed or event.ctrl_pressed or event.keycode != KEY_K:
        return
    if busy or not can_input():
        return
    get_viewport().set_input_as_handled()
    if event.shift_pressed:
        if links.is_empty():
            toast("没有可撤销的固定")
        else:
            detach(links.back().item, true)
        return
    _use()

func _use() -> void:
    var world = play_world()
    if not world: return
    var player = world.player
    var interactor = player.get_node_or_null("Interactor")
    if not interactor:
        toast("当前角色没有抓取组件")
        return
    var item = interactor.get("held")
    var hit := aim_at(world, player, item)
    if not item:
        if hit and hit.collider is RigidBody3D and find_link(hit.collider) >= 0:
            detach(hit.collider, true)
        else:
            toast("先拿起物品，再瞄准固定位置按 Alt+K")
        return
    if not movable(item):
        toast("只能固定手中的松散物品")
        return
    if hit.is_empty():
        toast("请瞄准 8 米内的车辆、物体或墙面")
        return
    var target = hit.collider
    # Native car collision proxies may be regenerated after loading.
    if target is AnimatableBody3D and target.get_parent() is RigidBody3D and target.get_parent().is_in_group("vehicle"):
        target=target.get_parent()
    if not allowed(item, target):
        toast("无法固定到这个目标")
        return
    var pose: Transform3D = item.global_transform
    # Keep the player's rotation but put the nearest collision surface just outside the target.
    var normal: Vector3 = hit.normal.normalized()
    pose.origin = hit.position + normal * (support(item, normal) + 0.012)
    busy = true
    var epoch := generation
    interactor.drop()
    await get_tree().physics_frame
    await get_tree().physics_frame
    busy = false
    if epoch != generation or not is_instance_valid(item) or not is_instance_valid(target) or not is_instance_valid(interactor) or interactor.get("held") == item:
        return
    if attach(item, target, pose):
        toast("已固定 · 瞄准它按 Alt+K 解除")
    else:
        toast("未能固定，物品已放下")

func aim_at(world, player, item) -> Dictionary:
    var ray = player.aim_ray()
    var q := PhysicsRayQueryParameters3D.create(ray[0],ray[0]+ray[1]*MAX_RANGE)
    var skip: Array[RID] = [player.get_rid()]
    if is_instance_valid(item) and item is CollisionObject3D: skip.append(item.get_rid())
    q.exclude = skip
    return world.get_world_3d().direct_space_state.intersect_ray(q)

func support(item: RigidBody3D, normal: Vector3) -> float:
    var reach := -INF
    for part in item.find_children("*","CollisionShape3D",true,false):
        if part.disabled or not part.shape or part.get_parent() != item: continue
        var xf: Transform3D = part.global_transform
        var ext: float = 0.0
        var s = part.shape
        if s is BoxShape3D:
            var d := xf.basis.transposed() * normal
            ext = d.abs().dot(s.size)*0.5
        elif s is SphereShape3D:
            ext = s.radius * (xf.basis.transposed()*normal).length()
        elif s is CapsuleShape3D:
            ext = s.radius + maxf(0.0,s.height*0.5-s.radius)*absf(xf.basis.y.dot(normal))
        elif s is CylinderShape3D:
            var v := xf.basis.transposed()*normal
            ext = absf(v.y)*s.height*0.5 + Vector2(v.x,v.z).length()*s.radius
        elif s is ConvexPolygonShape3D:
            for pt in s.points: ext = maxf(ext, -(xf.basis*pt).dot(normal))
        else:
            continue
        reach = maxf(reach, ext-(xf.origin-item.global_position).dot(normal))
    return clampf(reach if is_finite(reach) else 0.12,-1.0,3.5)

func movable(n) -> bool:
    return is_instance_valid(n) and n is RigidBody3D and n.is_inside_tree() and not n.is_in_group("vehicle") and not n.is_in_group("tld_cars") and not n.has_meta("road_traffic")

func find_link(item) -> int:
    if not is_instance_valid(item): return -1
    for i in links.size():
        if is_instance_valid(links[i].item) and links[i].item == item: return i
    return -1

func allowed(item, target) -> bool:
    if not movable(item) or not is_instance_valid(target) or not target.is_inside_tree() or links.size() >= MAX_LINKS:
        return false
    if not target is PhysicsBody3D or target is CharacterBody3D or target.has_meta("road_traffic"):
        return false
    if target == item or item.is_ancestor_of(target) or find_link(item)>=0: return false
    var ancestor=target.get_parent()
    while is_instance_valid(ancestor):
        if ancestor.has_meta("road_traffic") or ancestor is CharacterBody3D: return false
        ancestor=ancestor.get_parent()
    var cursor = target
    for i in links.size()+1:
        var index := find_link(cursor)
        if index < 0: return true
        cursor = links[index].target
        if not is_instance_valid(cursor) or cursor == item: return false
    return false

func attach(item, target, pose: Transform3D) -> bool:
    var world = play_world()
    if not world or not allowed(item,target) or not pose.is_finite(): return false
    if not world.is_ancestor_of(item) or not world.is_ancestor_of(target): return false
    if pose.origin.distance_to(world.player.global_position)>MAX_RANGE+5.0 and not restoring: return false
    if absf(target.global_transform.basis.determinant()) < 0.000001: return false
    var offset: Transform3D = target.global_transform.affine_inverse()*pose
    var record := {"item":item,"target":target,"offset":offset,
        "freeze":item.freeze,"mode":item.freeze_mode,"layer":item.collision_layer,
        "mask":item.collision_mask,"interpolation":item.physics_interpolation_mode}
    # The original node and owner stay intact, preserving the game's save IDs.
    item.linear_velocity = Vector3.ZERO
    item.angular_velocity = Vector3.ZERO
    item.freeze = true
    item.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
    item.collision_layer = ATTACHED_LAYER
    item.collision_mask = 0
    item.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
    item.global_transform = pose
    item.reset_physics_interpolation()
    item.set_meta("road_attached",true)
    links.append(record)
    saved_world = weakref(world)
    return true

func detach(item, announce := false) -> bool:
    var index := find_link(item)
    if index < 0: return false
    var record = links.pop_at(index)
    release(record)
    if announce: toast("已解除固定")
    return true

func release(record: Dictionary) -> void:
    var item = record.item
    if not is_instance_valid(item): return
    if item.has_meta("road_attached"): item.remove_meta("road_attached")
    item.physics_interpolation_mode = record.interpolation
    item.collision_layer = record.layer
    item.collision_mask = record.mask
    item.freeze_mode = record.mode
    item.freeze = record.freeze
    if not item.is_inside_tree() or record.freeze: return
    var target = record.target
    var vel := Vector3.ZERO
    if is_instance_valid(target) and target.is_inside_tree() and target is RigidBody3D:
        vel = target.linear_velocity+target.angular_velocity.cross(item.global_position-target.global_position)
    item.linear_velocity = vel
    item.angular_velocity = Vector3.ZERO
    item.sleeping = false

func reset_links() -> void:
    generation += 1
    for r in links: release(r)
    links.clear()
    waiting.clear()
    saved_world = null

func _exit_tree() -> void:
    reset_links()

func _physics_process(delta: float) -> void:
    if notice_time>0:
        notice_time-=delta
        if notice_time<=0 and is_instance_valid(notice): notice.hide()
    if links.is_empty() and waiting.is_empty(): return
    var world = play_world()
    if not links.is_empty() and (not world or not saved_world or saved_world.get_ref()!=world):
        for r in links: release(r)
        links.clear()
    if not world: return
    if not waiting.is_empty():
        retry -= delta
        retry_left -= delta
        if retry<=0:
            retry = 0.25
            restore_batch(world)
    if links.is_empty(): return
    # Parents are normally registered first. Recursion also handles attaching an existing assembly.
    var visiting := {}
    var by_item := {}
    for r in links:
        if is_instance_valid(r.item): by_item[r.item.get_instance_id()] = r
    for i in range(links.size()-1,-1,-1):
        var r = links[i]
        if not is_instance_valid(r.item) or not r.item.is_inside_tree():
            links.remove_at(i)
        elif not is_instance_valid(r.target) or not r.target.is_inside_tree():
            release(r)
            links.remove_at(i)
        else:
            follow(r,by_item,visiting)

func follow(r, index: Dictionary, visited: Dictionary) -> void:
    if not is_instance_valid(r.item) or not is_instance_valid(r.target) or not r.target.is_inside_tree(): return
    var id = r.item.get_instance_id()
    if visited.has(id): return
    visited[id] = true
    var parent_id = r.target.get_instance_id()
    if index.has(parent_id): follow(index[parent_id],index,visited)
    r.item.global_transform = r.target.global_transform * r.offset

func _collect(extra: Dictionary) -> void:
    var world = play_world()
    if not world or links.is_empty(): return
    var rows := []
    for r in links:
        if not is_instance_valid(r.item) or not is_instance_valid(r.target): continue
        if not world.is_ancestor_of(r.item) or not world.is_ancestor_of(r.target): continue
        var xf: Transform3D = r.offset
        rows.append({"a":str(world.get_path_to(r.item)), "b":str(world.get_path_to(r.target)),
            "a_id":save_id(r.item,world),"b_id":save_id(r.target,world),
            "a_scene":r.item.scene_file_path,"b_scene":r.target.scene_file_path,
            "tr":[xf.basis.x,xf.basis.y,xf.basis.z,xf.origin],
            "mask":r.mask,"layer":r.layer,"mode":r.mode,"freeze":r.freeze,"interpolation":r.interpolation})
    if not rows.is_empty(): extra[KEY] = rows

func save_id(n, world) -> String:
    var saves = get_node_or_null("/root/Saves")
    return str(saves.save_id_of(n,world)) if saves else ""

func _opening(_extra: Dictionary) -> void:
    reset_links()

func _restore(extra: Dictionary) -> void:
    reset_links()
    var data = extra.get(KEY,[])
    if not data is Array: return
    waiting = data.slice(0,MAX_LINKS)
    retry = 0.18
    retry_left = 20.0

func resolve(world, path: String, id: String, scene: String):
    for p in [path,id]:
        if p.is_empty() or p.begins_with("/") or ".." in p or ":" in p: continue
        var n = world.get_node_or_null(NodePath(p))
        if n and n is PhysicsBody3D and n.scene_file_path==scene: return n
    return null

var restoring := false
func restore_batch(world) -> void:
    var pending := []
    restoring = true
    for row in waiting:
        if not row is Dictionary or not row.has_all(["a","b","tr","a_id","b_id","a_scene","b_scene"]): continue
        var t = row.tr
        if not t is Array or t.size()!=4 or not t.all(func(x): return x is Vector3 and x.is_finite()): continue
        var a = resolve(world,str(row.a),str(row.a_id),str(row.a_scene))
        var b = resolve(world,str(row.b),str(row.b_id),str(row.b_scene))
        if not a or not b:
            pending.append(row)
            continue
        var basis := Basis(t[0],t[1],t[2])
        if t[3].length()>4096.0: continue
        if absf(basis.determinant()) < 0.0001 or absf(basis.determinant())>1000.0: continue
        if attach(a,b,b.global_transform*Transform3D(basis,t[3])):
            var r = links.back()
            for key in ["mask","layer"]:
                if row.get(key) is int and row[key]>=0 and row[key]<=0xffffffff: r[key]=row[key]
            if row.get("mode") is int and row.mode in [0,1]: r.mode=row.mode
            if row.get("interpolation") is int and row.interpolation in [0,1,2]: r.interpolation=row.interpolation
            if row.get("freeze") is bool: r.freeze=row.freeze
    restoring = false
    waiting = pending
    if retry_left <= 0 and not waiting.is_empty():
        get_parent().note("Attach: skipped %d missing objects" % waiting.size())
        waiting.clear()
