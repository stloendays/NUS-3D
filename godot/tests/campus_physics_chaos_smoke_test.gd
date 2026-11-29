extends SceneTree
## M31 contract: procedural rigid-body props, G-key impulse, range checks and scene isolation.

func _initialize() -> void:
    call_deferred("_run")


func _fail(reason: String) -> void:
    push_error("M31 campus physics chaos: " + reason)
    quit(1)


func _run() -> void:
    NUS3DServices.ensure_scene_services(self)
    var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
    if packed == null:
        _fail("main scene could not load")
        return
    var game: Node3D = packed.instantiate() as Node3D
    root.add_child(game)
    await process_frame
    await process_frame

    NUS3DServices.enter_test_playmode(game)

    var chaos: NUS3DCampusPhysicsChaos = game.get_node_or_null("PhysicsChaos") as NUS3DCampusPhysicsChaos
    var player: UTownPlayer = game.get_node_or_null("Player") as UTownPlayer
    var life: UTownCampusLife = game.get_node_or_null("CampusLife") as UTownCampusLife
    if chaos == null or player == null or life == null:
        _fail("physics chaos controller or existing player/campus-life service is missing")
        return
    if chaos.props.size() != 4:
        _fail("expected four campus props, found %d" % chaos.props.size())
        return

    var body_count: int = 0
    for prop_value in chaos.props:
        var prop: Dictionary = prop_value
        var body: RigidBody3D = prop.get("body") as RigidBody3D
        if body == null or body.get_node_or_null("PhysicsCollider") == null:
            _fail("a campus prop is missing its rigid body or collision shape")
            return
        body_count += 1
    if body_count != 4:
        _fail("rigid-body prop count changed")
        return

    var help: Label = game.get_node_or_null("HUD/Help") as Label
    if help == null or not help.text.contains("[G] kick props"):
        _fail("G-key physics interaction is missing from the bilingual HUD help")
        return

    # No prop is within range when the player moves to a distant test position.
    player.global_position = Vector3(300.0, 0.18, 300.0)
    var key := InputEventKey.new()
    key.keycode = KEY_G
    key.pressed = true
    chaos._unhandled_input(key)
    if chaos.kick_count != 0:
        _fail("a distant prop was kicked")
        return

    # Put one existing prop directly in front of the player and exercise the actual G handler.
    player.global_position = Vector3.ZERO
    player.rotation.y = 0.0
    player.movement_locked = false
    player.bicycle_mode = false
    life.bicycle_enabled = false
    life.on_shuttle = false
    life.interior_active = false
    var target: RigidBody3D = chaos.props[0]["body"] as RigidBody3D
    target.global_position = Vector3(0.0, 0.43, -2.0)
    target.linear_velocity = Vector3.ZERO
    chaos._unhandled_input(key)
    if chaos.kick_count != 1:
        _fail("G did not kick the nearest prop in range")
        return
    await physics_frame
    if target.linear_velocity.length() < 0.1:
        _fail("kick impulse did not move the rigid body")
        return
    if life.message.is_empty():
        _fail("kick action did not provide player-facing feedback")
        return

    # Cooldown prevents a single key-repeat burst from stacking impulses.
    var velocity_after_first: Vector3 = target.linear_velocity
    chaos._unhandled_input(key)
    if chaos.kick_count != 1:
        _fail("kick cooldown allowed repeated activation")
        return
    if life.interior_active:
        _fail("test setup unexpectedly entered an interior")
        return
    life.interior_active = true
    chaos.kick_cooldown = 0.0
    chaos._unhandled_input(key)
    if chaos.kick_count != 1:
        _fail("physics interaction ran while indoors")
        return
    life.interior_active = false

    # Existing pigeon and currency services remain present and separate.
    if game.get_node_or_null("PigeonMayhem") == null or game.get_node_or_null("Coins") == null:
        _fail("M30 pigeon or existing coin service disappeared")
        return

    print("PASS: M31 four rigid-body props, G-key kick, proximity, cooldown, indoor gate and feedback")
    game.queue_free()
    await process_frame
    quit(0)
