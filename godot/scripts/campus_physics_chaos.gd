extends Node3D
class_name NUS3DCampusPhysicsChaos
## Small, player-driven rigid-body sandbox props for the Town Green start area.
## G kicks the nearest prop; all props use simple built-in meshes and box/sphere colliders.

signal prop_kicked(prop_id: String)

const INTERACT_RADIUS: float = 4.8
const KICK_COOLDOWN: float = 0.42
const IMPULSE_STRENGTH: float = 7.8
const IMPACT_SPEED: float = 5.8

@onready var player: UTownPlayer = $"../Player"
@onready var life: UTownCampusLife = $"../CampusLife"

var props: Array[Dictionary] = []
var kick_cooldown: float = 0.0
var kick_count: int = 0
var impact_messages: int = 0

func _ready() -> void:
    _spawn_props()


func _process(delta: float) -> void:
    kick_cooldown = maxf(0.0, kick_cooldown - delta)
    for prop_value in props:
        var prop: Dictionary = prop_value
        var body: RigidBody3D = prop.get("body") as RigidBody3D
        if body == null or not is_instance_valid(body):
            continue
        var speed: float = body.linear_velocity.length()
        if speed >= IMPACT_SPEED and float(prop.get("impact_cooldown", 0.0)) <= 0.0:
            prop["impact_cooldown"] = 1.0
            _report_impact(body.global_position, str(prop.get("label", "Campus prop")))
        else:
            prop["impact_cooldown"] = maxf(0.0, float(prop.get("impact_cooldown", 0.0)) - delta)


func _unhandled_input(event: InputEvent) -> void:
    if not (event is InputEventKey):
        return
    var key: InputEventKey = event as InputEventKey
    if not key.pressed or key.echo or key.keycode != KEY_G:
        return
    if life.interior_active or life.on_shuttle or life.bicycle_enabled or player.movement_locked:
        return
    _kick_nearest_prop()


func _spawn_props() -> void:
    _make_ball("CampusFootball", "Football", Vector3(3.8, 0.43, -2.4), "#e2a34f")
    _make_bin("CampusWheelieBin", "Wheelie bin", Vector3(-4.0, 0.55, -3.2))
    _make_chair("CampusPlasticChair", "Plastic chair", Vector3(5.2, 0.53, 3.8))
    _make_ball("CampusBeachBall", "Beach ball", Vector3(-5.2, 0.36, 4.8), "#6ba9b7", 0.36)


func _make_ball(node_name: String, label: String, offset: Vector3,
        color: String, radius: float = 0.43) -> void:
    var body := RigidBody3D.new()
    body.name = node_name
    body.mass = 0.55 if radius < 0.4 else 0.72
    body.continuous_cd = true
    body.linear_damp = 0.32
    body.angular_damp = 0.22
    body.physics_material_override = _physics_material(0.42, 0.72)
    body.position = player.global_position + offset
    add_child(body)
    var visual := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    visual.mesh = mesh
    visual.material_override = _material(color)
    body.add_child(visual)
    var collision := CollisionShape3D.new()
    collision.name = "PhysicsCollider"
    var shape := SphereShape3D.new()
    shape.radius = radius
    collision.shape = shape
    body.add_child(collision)
    _register_prop(body, label)


func _make_bin(node_name: String, label: String, offset: Vector3) -> void:
    var body := RigidBody3D.new()
    body.name = node_name
    body.mass = 3.8
    body.continuous_cd = true
    body.linear_damp = 1.0
    body.angular_damp = 1.6
    body.physics_material_override = _physics_material(0.82, 0.08)
    body.position = player.global_position + offset
    add_child(body)
    _box(body, "BinBody", Vector3(0.0, 0.0, 0.0), Vector3(0.78, 0.92, 0.72), "#527f78")
    _box(body, "BinLid", Vector3(0.0, 0.49, 0.0), Vector3(0.86, 0.12, 0.79), "#354f4d")
    var collision := CollisionShape3D.new()
    collision.name = "PhysicsCollider"
    var shape := BoxShape3D.new()
    shape.size = Vector3(0.78, 0.92, 0.72)
    collision.shape = shape
    body.add_child(collision)
    _register_prop(body, label)


func _make_chair(node_name: String, label: String, offset: Vector3) -> void:
    var body := RigidBody3D.new()
    body.name = node_name
    body.mass = 2.1
    body.continuous_cd = true
    body.linear_damp = 0.9
    body.angular_damp = 1.4
    body.physics_material_override = _physics_material(0.74, 0.12)
    body.position = player.global_position + offset
    add_child(body)
    _box(body, "Seat", Vector3(0.0, 0.05, 0.0), Vector3(0.68, 0.12, 0.66), "#d17b63")
    _box(body, "Back", Vector3(0.0, 0.43, 0.27), Vector3(0.68, 0.72, 0.10), "#d17b63")
    for x in [-0.25, 0.25]:
        for z in [-0.24, 0.24]:
            _box(body, "ChairLeg", Vector3(x, -0.34, z), Vector3(0.075, 0.70, 0.075), "#8e5548")
    var collision := CollisionShape3D.new()
    collision.name = "PhysicsCollider"
    var shape := BoxShape3D.new()
    shape.size = Vector3(0.72, 0.84, 0.70)
    collision.shape = shape
    collision.position.y = 0.04
    body.add_child(collision)
    _register_prop(body, label)


func _box(parent: Node3D, node_name: String, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    visual.name = node_name
    var mesh := BoxMesh.new()
    mesh.size = size
    visual.mesh = mesh
    visual.position = at
    visual.material_override = _material(color)
    parent.add_child(visual)
    return visual


func _register_prop(body: RigidBody3D, label: String) -> void:
    props.append({
        "body": body,
        "label": label,
        "impact_cooldown": 0.0
    })


func _kick_nearest_prop() -> void:
    if kick_cooldown > 0.0:
        return
    var nearest: Dictionary = {}
    var best_distance: float = INTERACT_RADIUS
    for prop_value in props:
        var prop: Dictionary = prop_value
        var body: RigidBody3D = prop.get("body") as RigidBody3D
        if body == null or not is_instance_valid(body):
            continue
        var distance: float = Vector2(
            body.global_position.x - player.global_position.x,
            body.global_position.z - player.global_position.z
        ).length()
        if distance < best_distance:
            best_distance = distance
            nearest = prop
    if nearest.is_empty():
        life.message = _t("附近没有可以踢的东西。鸽子也暂时安全。", "Nothing to kick nearby. The pigeons are safe for now.")
        life.message_time = 2.5
        return
    var body: RigidBody3D = nearest["body"] as RigidBody3D
    var direction: Vector3 = -player.global_transform.basis.z
    direction.y = 0.0
    direction = direction.normalized()
    body.apply_central_impulse(direction * IMPULSE_STRENGTH + Vector3.UP * 2.8)
    body.apply_torque_impulse(Vector3(
        randf_range(-1.8, 1.8), randf_range(-2.5, 2.5), randf_range(-1.8, 1.8)))
    kick_cooldown = KICK_COOLDOWN
    kick_count += 1
    var label: String = str(nearest.get("label", "object"))
    life.message = _t("你踢飞了%s！校方正在研究这项体育活动。", "You launched the %s! Campus Recreation is reviewing this sport.") % label
    life.message_time = 3.8
    prop_kicked.emit(str(body.name))


func _report_impact(position: Vector3, label: String) -> void:
    impact_messages += 1
    var nearby_student: bool = false
    for state_value in life.pedestrians:
        var state: Dictionary = state_value
        var actor: Node3D = state.get("node") as Node3D
        if actor == null or not bool(state.get("ambient", false)):
            continue
        var distance: float = Vector2(
            actor.global_position.x - position.x,
            actor.global_position.z - position.z
        ).length()
        if distance < 3.5:
            nearby_student = true
            break
    if nearby_student:
        life.message = _t("%s发生碰撞！附近同学决定假装什么都没看见。", "%s collision! Nearby students have decided they saw nothing.") % label
        life.message_time = 3.0


func _physics_material(friction: float, bounce: float) -> PhysicsMaterial:
    var material := PhysicsMaterial.new()
    material.friction = friction
    material.bounce = bounce
    return material


func _material(hex: String) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = Color.html(hex)
    material.roughness = 0.86
    return material


func _t(zh: String, en: String) -> String:
    var language: NUS3DGameLanguage = get_node_or_null("/root/GameLanguage") as NUS3DGameLanguage
    return language.choose(zh, en) if language != null else en
