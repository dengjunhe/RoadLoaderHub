# AI Traffic · runden
# 移植者：Dengjunhe   |   RoadLoader · single-player Godot edition
extends Node

const PREF := "user://roadloader_ai_traffic.cfg"
const NAMES := ["关闭", "稀疏", "正常", "繁忙"]
const PERIOD := [0.0, 32.0, 17.0, 8.5]
const LIMITS := [0, 2, 4, 6]
const HARD_LIMIT := 8
const LANE := 1.52
const CARS := ["Car 02", "Car 03", "Car 04", "Car 05", "Car 06", "Car 07", "Car 08", "Car 10", "Car 11"]
var world
var origin
var centerline
var terrain
var driveway
var choices := []
var fleet: Array = []
var density := 2
var spawn_clock := 4.0
var command := false
var cleanup := 0.0
var serial := 0
var last_spawn_time := 0
var rng := RandomNumberGenerator.new()
var notice: Label
var notice_time := 0.0

func _ready() -> void:
    process_physics_priority = -40
    var file := ConfigFile.new()
    if file.load(PREF) == OK:
        density = clampi(int(file.get_value("traffic","density",2)),0,3)
    rng.randomize()
    get_parent().note("AI Traffic   |   Alt+J  /  Alt+Shift+J")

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

func message(text: String) -> void:
    if not is_instance_valid(notice):
        var layer := CanvasLayer.new()
        layer.layer = 115
        add_child(layer)
        notice = Label.new()
        var font := SystemFont.new()
        font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","Segoe UI"])
        notice.add_theme_font_override("font",font)
        notice.add_theme_font_size_override("font_size",17)
        notice.add_theme_color_override("font_color", Color("ffcd91"))
        notice.add_theme_constant_override("outline_size",6)
        notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
        layer.add_child(notice)
        notice.set_anchors_preset(Control.PRESET_CENTER_TOP)
    notice.text = text
    notice.offset_top = 46
    notice.offset_bottom = 82
    notice.offset_left = -370
    notice.offset_right = 370
    notice.show()
    notice_time = 3.2
    get_parent().note("AI Traffic | "+text)

func _input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo or event.keycode != KEY_J or not event.alt_pressed or not can_input():
        return
    get_viewport().set_input_as_handled()
    if event.ctrl_pressed:
        clear_traffic()
        spawn_clock = 12.0
        message("已清理临时车流  ·  "+NAMES[density])
    elif event.shift_pressed:
        density = (density+1)%NAMES.size()
        spawn_clock = 2.0
        var cfg := ConfigFile.new()
        cfg.set_value("traffic","density",density)
        var saved := cfg.save(PREF)==OK
        if density==0: clear_traffic()
        message("车流密度  ·  "+NAMES[density]+("   |   Alt+J 生成车辆" if saved else "  ·  本局有效"))
    else:
        command = true

func occupied(body) -> bool:
    if not is_instance_valid(body): return false
    var passengers = body.get("occupants")
    return passengers is Array and passengers.any(func(n):return is_instance_valid(n))

func release(body) -> void:
    if not is_instance_valid(body): return
    if occupied(body):
        # Never remove a vehicle with a player aboard.
        if body.has_meta("road_traffic"): body.remove_meta("road_traffic")
        body.can_sleep = true
        body.steer_input = 0.0
        body.steer = 0.0
        return
    body.queue_free()

func clear_traffic() -> void:
    for ai in fleet: release(ai.car)
    fleet.clear()
    command = false

func _exit_tree() -> void:
    clear_traffic()

func bind_world(next) -> void:
    clear_traffic()
    choices.clear()
    spawn_clock = 4.0
    world = next
    centerline = null
    origin = null
    driveway = null
    terrain = null
    if not is_instance_valid(world): return
    var road = world.get("road")
    if not is_instance_valid(road): return
    centerline = road.get("line")
    terrain = world.get("terrain")
    origin = world.get_node_or_null("FloatingOrigin")
    driveway = world.get_node_or_null("HouseRoad")
    var menu = get_node_or_null("/root/Menu")
    if menu and is_instance_valid(menu.get("dev_tools")):
        for opt in menu.dev_tools.all_spawnables():
            if opt.label in CARS and opt.what is PackedScene:
                choices.append(opt.what)

func world_pos(local_pos:Vector3) -> Vector3:
    return origin.to_world(local_pos) if is_instance_valid(origin) else local_pos

func local_pos_of(global:Vector3) -> Vector3:
    return origin.to_local(global) if is_instance_valid(origin) else global

func xz(at:Vector3) -> Vector2:
    return Vector2(at.x,at.z)

# The game supplies road control points every 100 metres, in absolute world space.
# Interpolate their actual tangents so steering is continuous through segment boundaries.
func main_point(s:float) -> Vector2:
    var segment := floori(s*0.01)
    var t := s*0.01-segment
    var a:Vector2 = centerline.at(segment)
    var b:Vector2 = centerline.at(segment+1)
    var yaw_a:float = centerline.yaw_at(segment)
    var yaw_b:float = centerline.yaw_at(segment+1)
    var ta := Vector2(-sin(yaw_a),-cos(yaw_a))*100.0
    var tb := Vector2(-sin(yaw_b),-cos(yaw_b))*100.0
    return a.lerp(b,t*t*(3.0-2.0*t)) + ta*t*(t-1.0)*(t-1.0) + tb*t*t*(t-1.0)

func drive_points():
    if not is_instance_valid(driveway): return null
    var points = driveway.get("_xz")
    if not points is PackedVector2Array or points.size() < 3: return null
    return points

func point(s:float, side:bool) -> Vector2:
    if not side: return main_point(s)
    var points = drive_points()
    if points == null: return Vector2.ZERO
    var u := clampf(s*0.2,0.0,float(points.size()-1))
    var k := mini(floori(u),points.size()-2)
    return points[k].lerp(points[k+1],u-k)

func heading(s:float, side:bool) -> Vector2:
    return (point(s+3.0,side)-point(s-3.0,side)).normalized()

func lane(s:float, direction:int, side:bool) -> Vector2:
    var f := heading(s,side)*direction
    return point(s,side)+Vector2(-f.y,f.x)*(0.0 if side else LANE)

func nearest_main(p:Vector2) -> float:
    var k:int = centerline.nearest(p)
    var best := INF
    var result := 0.0
    for index in range(k-1,k+2):
        var a:Vector2=centerline.at(index)
        var b:Vector2=centerline.at(index+1)
        var foot := Geometry2D.get_closest_point_to_segment(p,a,b)
        var distance := p.distance_squared_to(foot)
        if distance<best:
            best=distance
            result=index*100.0+100.0*a.distance_to(foot)/maxf(0.1,a.distance_to(b))
    for i in 2: result += (p-main_point(result)).dot(heading(result,false))
    return result

func nearest_drive(p:Vector2) -> float:
    var points = drive_points()
    if points==null: return -1.0
    var best := 42.0*42.0
    var s := -1.0
    for i in range(points.size()-1):
        var foot := Geometry2D.get_closest_point_to_segment(p,points[i],points[i+1])
        var distance := p.distance_squared_to(foot)
        if distance < best:
            best=distance
            s = 5.0*(i+points[i].distance_to(foot)/maxf(0.1,points[i].distance_to(points[i+1])))
    return s

func ray(a: Vector3, b: Vector3, mask:int, ignore: Array[RID]=[]) -> Dictionary:
    var params := PhysicsRayQueryParameters3D.create(a,b,mask,ignore)
    return world.get_world_3d().direct_space_state.intersect_ray(params)

func road_surface(p:Vector2, side:bool) -> Dictionary:
    var h:float = terrain.world_height(p.x,p.y)
    var guess := local_pos_of(Vector3(p.x,h,p.y))
    var ground := ray(guess+Vector3.UP*14,guess-Vector3.UP*16,1)
    if ground.is_empty() or ground.normal.y<0.78: return {}
    if not side and not world.road.is_ancestor_of(ground.collider): return {}
    if side and not (driveway.is_ancestor_of(ground.collider) or terrain.is_ancestor_of(ground.collider)): return {}
    return ground

func free_space(xf:Transform3D) -> bool:
    var box := BoxShape3D.new()
    box.size = Vector3(3.35,2.95,11.0)
    var q := PhysicsShapeQueryParameters3D.new()
    q.shape = box
    q.transform = xf.translated_local(Vector3.UP*0.9)
    q.collision_mask = 0x7ffffff & ~1
    if not world.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty(): return false
    for ai in fleet:
        if is_instance_valid(ai.car) and xf.origin.distance_to(ai.car.global_position)<33.0: return false
    return true

func attempt_spawn(force:bool=false) -> bool:
    if not is_instance_valid(world) or not is_instance_valid(centerline) or not is_instance_valid(terrain) or choices.is_empty():
        if force: message("当前地图没有可用的公路或车型")
        return false
    if fleet.size() >= HARD_LIMIT:
        if force: message("临时车辆已到上限  ·  Ctrl+Alt+J 清理")
        return false
    var here := xz(world_pos(world.player.global_position))
    var s := nearest_main(here)
    var side := false
    if here.distance_to(main_point(s))>160.0:
        if not force: return false
        s = nearest_drive(here)
        if s<0.0 or s>280.0:
            message("请靠近主路或出生点车道")
            return false
        side=true
        for ai in fleet:
            if ai.side:
                message("支路已有车辆  ·  主路可生成更多")
                return false
    var first := 1 if rng.randf() > 0.5 else -1
    for i in 6:
        var direction := first if i%2==0 else -first
        var delta_s := (54.0 if force else 108.0)+int(i/2)*27.0
        var at := s-direction*delta_s
        if side:
            at = maxf(25.0,s+24.0+9.0*i)
            direction=1
        var p := lane(at,direction,side)
        if p.distance_to(here)<16.0 or p.distance_to(here)>244.0: continue
        var hit := road_surface(p,side)
        if hit.is_empty(): continue
        var dir := heading(at,side)*direction
        var f := Vector3(dir.x,0,dir.y).slide(hit.normal).normalized()
        var xf := Transform3D(Basis.looking_at(f,hit.normal),hit.position+hit.normal*0.83)
        if not free_space(xf): continue
        var car = choices[rng.randi_range(0,choices.size()-1)].instantiate()
        if not car is RigidBody3D or not car.has_method("forward_speed") or not "saveable" in car:
            car.free()
            continue
        serial+=1
        car.name="RoadTraffic%d"%serial
        car.saveable=false
        car.set_meta("road_traffic",true)
        car.transform = world.global_transform.affine_inverse()*xf
        world.add_child(car)
        car.brakes_when_empty=false
        car.handbrake_on=false
        car.handbrake_input=false
        var day = world.get_node_or_null("DayNight")
        if day and car.has_method("set_lights"):
            car.set_lights(day.hour()<6.5 or day.hour()>=19.0)
        car.can_sleep=false
        car.sleeping=false
        var speed := rng.randf_range(13.0,19.0) if not side else 7.5
        car.linear_velocity = f*speed*0.78
        var ai={"car":car,"s":at,"dir":direction,"side":side,"cruise":speed,
            "age":0.0,"blocked":0.0,"sensor":0.0,"safe":speed,"steer":0.0,"off":0.0}
        fleet.append(ai)
        if force: message("已生成 1 辆  ·  当前 %d 辆   |   Alt+Shift+J 调节密度"%fleet.size())
        return true
    if force: message("附近没有空闲路段，请靠近主路稍后再试")
    return false

func clear_speed(car, speed:float, desired:float) -> float:
    var xf:Transform3D=car.global_transform
    var braking := clampf(7.0+speed*0.68+speed*speed/13.0,10.0,54.0)
    var safe := desired
    var skip: Array[RID] = [car.get_rid()]
    # Doors, bumpers and the pedestrian proxy have separate bodies, sometimes
    # created after spawning. Recast past our own parts to see the road ahead.
    for offset in [-0.66,0.0,0.66]:
        var from:Vector3 = xf*Vector3(offset,0.13,-1.4)
        var to:Vector3 = from-xf.basis.z*braking
        var hit := ray(from,to,0x7ffffff & ~1,skip)
        while not hit.is_empty() and car.is_ancestor_of(hit.collider) and skip.size()<16:
            skip.append(hit.rid)
            hit = ray(from,to,0x7ffffff & ~1,skip)
        if hit.is_empty(): continue
        var gap:float = from.distance_to(hit.position)
        var closing := 0.0
        var other = hit.collider
        if other is AnimatableBody3D: other = other.get_parent()
        if other is RigidBody3D:
            closing=maxf(0.0,-other.linear_velocity.dot(xf.basis.z))
        safe=minf(safe,clampf((gap-4.8)*0.62+closing*0.7,0.0,desired))
    return safe

func drive(ai,dt:float,player_pos:Vector3) -> bool:
    var car = ai.car
    if not is_instance_valid(car) or not car.is_inside_tree() or occupied(car): return false
    # The game's distance culling can suspend individual rigid bodies before
    # the scene node leaves the tree. Never apply forces to a suspended car.
    if not PhysicsServer3D.body_get_space(car.get_rid()).is_valid(): return false
    if ai.side and drive_points()==null: return false
    ai.age+=dt
    var pos:Vector3 = car.global_position
    var distance := pos.distance_to(player_pos)
    if distance>295 or pos.y<player_pos.y-160: return false
    var current := xz(world_pos(pos))
    var tangent := heading(ai.s,ai.side)
    ai.s+=clampf((current-point(ai.s,ai.side)).dot(tangent),-4.0,4.0)
    if ai.side and ai.s > (drive_points().size()-1)*5.0-11.0:
        # Join the near lane at the end of the single-lane driveway.
        ai.s = nearest_main(current)
        ai.dir=1
        ai.side=false
        ai.cruise=rng.randf_range(13.5,17.5)
    var f:Vector3 = -car.global_basis.z
    var speed:float = maxf(0.0,car.linear_velocity.dot(f))
    var error:float = current.distance_to(lane(ai.s,ai.dir,ai.side))
    var bad:bool = car.global_basis.y.y<0.48 or error>8.0
    ai.off = ai.off+dt if bad else maxf(0.0,ai.off-dt)
    if ai.off>5.0 and distance>22: return false
    var look := clampf(5.0+speed*0.51,6.5,16.0)
    var target := lane(ai.s+look*ai.dir,ai.dir,ai.side)
    var delta := target-current
    var forward := xz(f).normalized()
    var angle:float = -forward.angle_to(delta.normalized())
    # Pure pursuit. Game steering is an angle in radians, positive to the left.
    var turn := clampf(atan2(5.0*sin(angle),maxf(delta.length(),1.0)),-0.44,0.44)
    if absf(angle)>1.2: turn=signf(angle)*0.44
    ai.steer=move_toward(ai.steer,turn,0.88*dt)
    ai.sensor-=dt
    if ai.sensor<=0.0:
        ai.sensor=0.10+rng.randf_range(0,0.025)
        ai.safe=clear_speed(car,speed,ai.cruise)
    var want := minf(ai.safe, ai.cruise/(1.0+absf(turn)*6.0))
    if ai.side and ai.s > (drive_points().size()-1)*5.0-34.0: want=minf(want,4.5)
    if bad: want=0.0
    ai.blocked = ai.blocked+dt if speed<0.62 else 0.0
    if ai.blocked>24.0 and distance>23.0: return false
    car.steer=ai.steer
    car.steer_input=clampf(ai.steer/maxf(0.01,car.max_steer),-1.0,1.0)
    car.handbrake_on=false
    car.handbrake_input=false
    car.hold_brake=0.0
    car.brake_input=clampf((speed-want)/6.0,0.0,1.0)
    car.gear=clampi(1+int(speed/7.5),1,3)
    if not bad and ai.age>0.30:
        var accel:=clampf((want-speed)*1.32+0.29+f.y*9.8,-8.7,3.25)
        if want < 0.5 and speed < 1.1:
            car.handbrake_input=true
            car.handbrake_on=true
            # Hold a full stop also on mild slopes. Preserve vertical suspension motion.
            var v:Vector3 = car.linear_velocity
            var flat := Vector2(v.x,v.z).move_toward(Vector2.ZERO,12.0*dt)
            car.linear_velocity=Vector3(flat.x,v.y,flat.y)
            accel=0
        car.apply_central_force(f*car.mass*accel)
    return true

func _physics_process(dt:float) -> void:
    if notice_time>0:
        notice_time-=dt
        if notice_time<=0 and is_instance_valid(notice): notice.hide()
    var active = play_world()
    if active!=world or (not is_instance_valid(world) and not fleet.is_empty()):
        bind_world(active)
    if not is_instance_valid(active): return
    if not is_instance_valid(centerline) or choices.is_empty():
        cleanup-=dt
        if cleanup<=0:
            bind_world(active)
            cleanup=2.0
        return
    if get_tree().paused: return
    for i in range(fleet.size()-1,-1,-1):
        var ai = fleet[i]
        if not drive(ai,dt,active.player.global_position):
            release(ai.car)
            fleet.remove_at(i)
    if command:
        command = false
        if Time.get_ticks_msec()-last_spawn_time>500:
            last_spawn_time=Time.get_ticks_msec()
            attempt_spawn(true)
        spawn_clock=maxf(spawn_clock,3.0)
    if density==0 or fleet.size()>=LIMITS[density]: return
    spawn_clock-=dt
    if spawn_clock<=0.0:
        spawn_clock=PERIOD[density]*rng.randf_range(0.80,1.20) if attempt_spawn(false) else 3.5
