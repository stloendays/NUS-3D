extends Node3D
class_name NUS3DPigeonMayhem
## Lightweight procedural pigeon flock for the Town Green spawn area.
## E scatters nearby birds; all motion is visual and uses no physics bodies.

signal flock_startled(count: int)

const FLOCK_SIZE: int = 5
const SCARE_RADIUS: float = 18.0
const SCARE_COOLDOWN: float = 3.5
const FLIGHT_TIME: float = 1.15
const WANDER_RADIUS: float = 5.5

@onready var player: UTownPlayer = $"../Player"
@onready var life: UTownCampusLife = $"../CampusLife"

var birds: Array[Dictionary] = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var scare_cooldown: float = 0.0
var scare_count: int = 0
var next_wander_at: float = 0.0

func _ready() -> void:
    rng.seed = 301129
    _spawn_flock()


func _process(delta: float) -> void:
    scare_cooldown = maxf(0.0, scare_cooldown - delta)
    var now: float = float(Time.get_ticks_msec()) / 1000.0
    if now >= next_wander_at:
        next_wander_at = now + rng.randf_range(3.0, 6.0)
        _choose_wander_targets()
    for bird_value in birds:
        var bird: Dictionary = bird_value
        var root: Node3D = bird.get("root") as Node3D
        if root == null or not is_instance_valid(root):
            continue
        var state: String = str(bird.get("state", "idle"))
        var phase: float = float(bird.get("phase", 0.0)) + delta * 7.0
        bird["phase"] = phase
        var body: Node3D = bird.get("body") as Node3D
        var head: Node3D = bird.get("head") as Node3D
        var left_wing: Node3D = bird.get("left_wing") as Node3D
        var right_wing: Node3D = bird.get("right_wing") as Node3D
        if state == "flying":
            var velocity: Vector3 = bird.get("velocity", Vector3.ZERO)
            root.global_position += velocity * delta
            velocity.y -= 5.2 * delta
            bird["velocity"] = velocity
            bird["flight_remaining"] = float(bird.get("flight_remaining", 0.0)) - delta
            root.rotation.z = lerpf(root.rotation.z, -0.18, delta * 5.0)
            left_wing.rotation.z = sin(phase * 2.1) * 0.95
            right_wing.rotation.z = -sin(phase * 2.1) * 0.95
            if float(bird["flight_remaining"]) <= 0.0:
                bird["state"] = "returning"
                bird["target"] = bird.get("home", root.global_position) + Vector3(
                    rng.randf_range(-1.8, 1.8), 0.0, rng.randf_range(-1.8, 1.8))
            continue
        if state == "returning":
            var target: Vector3 = bird.get("target", bird.get("home", root.global_position))
            root.global_position = root.global_position.move_toward(target, 5.5 * delta)
            root.rotation.z = lerpf(root.rotation.z, 0.0, delta * 3.0)
            left_wing.rotation.z = lerpf(left_wing.rotation.z, 0.0, delta * 5.0)
            right_wing.rotation.z = lerpf(right_wing.rotation.z, 0.0, delta * 5.0)
            if root.global_position.distance_to(target) < 0.24:
                bird["state"] = "idle"
                bird["home"] = target
                root.global_position = target
            continue
        var wander_target: Vector3 = bird.get("target", bird.get("home", root.global_position))
        var offset: Vector3 = wander_target - root.global_position
        if offset.length() > 0.35:
            root.global_position += offset.normalized() * minf(0.72 * delta, offset.length())
            root.rotation.y = lerp_angle(root.rotation.y, atan2(-offset.x, -offset.z), delta * 3.0)
            bird["state"] = "wandering"
        else:
            bird["state"] = "idle"
        if body != null:
            body.position.y = sin(phase) * 0.018
        if head != null:
            head.rotation.x = 0.10 + maxf(0.0, sin(phase * 0.43)) * 0.16
        left_wing.rotation.z = sin(phase * 0.5) * 0.06
        right_wing.rotation.z = -sin(phase * 0.5) * 0.06


func _unhandled_input(event: InputEvent) -> void:
    if not (event is InputEventKey):
        return
    var key: InputEventKey = event as InputEventKey
    if not key.pressed or key.echo or key.keycode != KEY_E:
        return
    if life.interior_active or life.on_shuttle or life.bicycle_enabled:
        return
    _scare_nearby_flock()


func _spawn_flock() -> void:
    var offsets: Array[Vector3] = [
        Vector3(-7.0, 0.0, -5.0),
        Vector3(-3.5, 0.0, 7.0),
        Vector3(4.5, 0.0, -6.0),
        Vector3(8.0, 0.0, 3.0),
        Vector3(1.0, 0.0, 11.0)
    ]
    for index in range(FLOCK_SIZE):
        var root := Node3D.new()
        root.name = "CampusPigeon_%02d" % (index + 1)
        add_child(root)
        var home: Vector3 = player.global_position + offsets[index]
        home.y = 0.02
        root.global_position = home
        var body := Node3D.new()
        body.name = "BodyPivot"
        root.add_child(body)
        _add_ellipsoid(body, "Body", Vector3(0.0, 0.48, 0.0), Vector3(0.32, 0.25, 0.43), _material("#77838a"))
        _add_ellipsoid(body, "Breast", Vector3(0.0, 0.40, -0.17), Vector3(0.25, 0.21, 0.24), _material("#aab2b5"))
        var head := Node3D.new()
        head.name = "HeadPivot"
        head.position = Vector3(0.0, 0.67, -0.29)
        body.add_child(head)
        _add_ellipsoid(head, "Head", Vector3.ZERO, Vector3(0.17, 0.17, 0.17), _material("#69777d"))
        _add_ellipsoid(head, "NeckPatch", Vector3(0.0, -0.105, 0.035), Vector3(0.105, 0.12, 0.09), _material("#557c77"))
        var beak := MeshInstance3D.new()
        beak.name = "Beak"
        var beak_mesh := BoxMesh.new()
        beak_mesh.size = Vector3(0.105, 0.075, 0.18)
        beak.mesh = beak_mesh
        beak.position = Vector3(0.0, -0.015, -0.19)
        beak.material_override = _material("#d8a45c")
        head.add_child(beak)
        for side in [-1.0, 1.0]:
            _add_ellipsoid(head, "Eye", Vector3(side * 0.105, 0.035, -0.105),
                Vector3(0.035, 0.04, 0.035), _material("#f5e6c7"))
            _add_ellipsoid(head, "Pupil", Vector3(side * 0.119, 0.035, -0.132),
                Vector3(0.018, 0.022, 0.018), _material("#252a2b"))
        var left_wing := _make_wing(body, -1.0)
        var right_wing := _make_wing(body, 1.0)
        _add_ellipsoid(body, "Tail", Vector3(0.0, 0.50, 0.36),
            Vector3(0.19, 0.09, 0.25), _material("#626e75"))
        for side in [-1.0, 1.0]:
            var leg := MeshInstance3D.new()
            var leg_mesh := CylinderMesh.new()
            leg_mesh.top_radius = 0.025
            leg_mesh.bottom_radius = 0.018
            leg_mesh.height = 0.19
            leg.mesh = leg_mesh
            leg.position = Vector3(side * 0.11, 0.16, -0.015)
            leg.material_override = _material("#c98c58")
            root.add_child(leg)
            _add_ellipsoid(root,"Foot",Vector3(side * 0.11,0.058,-0.065),Vector3(0.073,0.046,0.125),_material("#ec9451"))
        birds.append({
            "root": root, "body": body, "head": head,
            "left_wing": left_wing, "right_wing": right_wing,
            "home": home, "target": home, "state": "idle",
            "velocity": Vector3.ZERO, "flight_remaining": 0.0,
            "phase": float(index) * 1.7
        })


func _make_wing(parent: Node3D, side: float) -> Node3D:
    var pivot := Node3D.new()
    pivot.name = "LeftWing" if side < 0.0 else "RightWing"
    pivot.position = Vector3(side * 0.22, 0.53, 0.02)
    parent.add_child(pivot)
    var wing := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.34, 0.055, 0.43)
    wing.mesh = mesh
    wing.position = Vector3(side * 0.12, 0.0, 0.02)
    wing.rotation.y = side * -0.16
    wing.material_override = _material("#89969b")
    pivot.add_child(wing)
    return pivot


func _add_ellipsoid(parent: Node3D, node_name: String, at: Vector3,
        dimensions: Vector3, material: Material) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = node_name
    var mesh := SphereMesh.new()
    mesh.radius = 0.5
    mesh.height = 1.0
    mesh_instance.mesh = mesh
    mesh_instance.scale = dimensions * 2.0
    mesh_instance.position = at
    mesh_instance.material_override = material
    parent.add_child(mesh_instance)
    return mesh_instance


func _material(hex: String) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = Color.html(hex)
    material.roughness = 0.92
    return material


func _choose_wander_targets() -> void:
    for bird_value in birds:
        var bird: Dictionary = bird_value
        if str(bird.get("state", "idle")) in ["flying", "returning"]:
            continue
        var home: Vector3 = bird.get("home", Vector3.ZERO)
        bird["target"] = home + Vector3(
            rng.randf_range(-WANDER_RADIUS, WANDER_RADIUS), 0.0,
            rng.randf_range(-WANDER_RADIUS, WANDER_RADIUS))


func _scare_nearby_flock() -> void:
    if scare_cooldown > 0.0:
        return
    var nearby: int = 0
    for bird_value in birds:
        var bird: Dictionary = bird_value
        var root: Node3D = bird.get("root") as Node3D
        if root == null or root.global_position.distance_to(player.global_position) > SCARE_RADIUS:
            continue
        if str(bird.get("state", "idle")) == "flying":
            continue
        nearby += 1
        var away: Vector3 = root.global_position - player.global_position
        away.y = 0.0
        if away.length() < 0.1:
            away = Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0))
        away = away.normalized()
        bird["state"] = "flying"
        bird["velocity"] = away * rng.randf_range(3.0, 5.0) + Vector3.UP * rng.randf_range(3.5, 5.5)
        bird["flight_remaining"] = FLIGHT_TIME + rng.randf_range(0.0, 0.45)
    if nearby == 0:
        life.message = _t("附近没有鸽子。它们可能正在开会。", "No pigeons nearby. They may be in a meeting.")
        life.message_time = 2.5
        return
    scare_cooldown = SCARE_COOLDOWN
    scare_count += 1
    life.message = _t("你惊动了 %d 只鸽子！鸽子理事会已收到投诉。", 
        "You startled %d pigeons! The Pigeon Council has filed a complaint.") % nearby
    life.message_time = 4.0
    flock_startled.emit(nearby)


func _t(zh: String, en: String) -> String:
    var language: NUS3DGameLanguage = get_node_or_null("/root/GameLanguage") as NUS3DGameLanguage
    return language.choose(zh, en) if language != null else en
