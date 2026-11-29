extends SceneTree
## M31 visual review: capture the real physics props before and after a kick.

func _initialize() -> void:
    call_deferred("_render")


func _fail(reason: String) -> void:
    push_error("M31 physics chaos visual review: " + reason)
    quit(1)


func _render() -> void:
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
    var intro: Node = game.get_node_or_null("Intro")
    if intro != null:
        if intro.has_method("finish_intro"):
            intro.call("finish_intro")
        intro.set_process(false)
        intro.set_physics_process(false)
    await process_frame

    var player: UTownPlayer = game.get_node_or_null("Player") as UTownPlayer
    var chaos: NUS3DCampusPhysicsChaos = game.get_node_or_null("PhysicsChaos") as NUS3DCampusPhysicsChaos
    var hud: CanvasLayer = game.get_node_or_null("HUD") as CanvasLayer
    if player == null or chaos == null or hud == null:
        _fail("player, physics controller or HUD is missing")
        return
    if DisplayServer.get_name() == "headless":
        _fail("visual review requires an X11 display")
        return
    player.set_physics_process(false)
    player.visible = false
    hud.visible = true
    for child in game.get_children():
        if child is CanvasLayer and child != hud:
            (child as CanvasLayer).visible = false
    var coins: Node = game.get_node_or_null("Coins")
    if coins != null:
        var coin_ui: CanvasLayer = coins.get("interface") as CanvasLayer
        if coin_ui != null:
            coin_ui.visible = false
    var ddl: Node = game.get_node_or_null("DDLStory")
    if ddl != null:
        ddl.set_process(false)
        var mission_layer: CanvasLayer = ddl.get("display_layer") as CanvasLayer
        if mission_layer != null:
            mission_layer.visible = false

    var camera := Camera3D.new()
    camera.name = "M31_ReviewCamera"
    camera.fov = 62.0
    camera.far = 1200.0
    game.add_child(camera)
    camera.make_current()
    var output: String = ProjectSettings.globalize_path("res://review_previews")
    if DirAccess.make_dir_recursive_absolute(output) != OK:
        _fail("could not create review output directory")
        return

    var centre: Vector3 = player.global_position + Vector3(0.0, 0.4, 0.0)
    camera.global_position = centre + Vector3(12.0, 10.0, 17.0)
    camera.look_at(centre, Vector3.UP)
    if not await _save_capture(output, "M31_CAMPUS_PROPS.png"):
        _fail("campus props screenshot failed")
        return

    var target: RigidBody3D = chaos.props[0]["body"] as RigidBody3D
    target.apply_central_impulse(Vector3(0.0, 3.0, -9.0))
    for _frame in range(14):
        await physics_frame
    if not await _save_capture(output, "M31_PHYSICS_CHAOS.png"):
        _fail("physics chaos screenshot failed")
        return

    print("PASS: M31 genuine Godot viewport captures for campus props and kicked football")
    game.queue_free()
    await process_frame
    quit(0)


func _save_capture(output: String, filename: String) -> bool:
    for _frame in range(4):
        await process_frame
    await RenderingServer.frame_post_draw
    var frame: Image = root.get_texture().get_image()
    if frame == null or frame.is_empty() or frame.get_width() < 400 or frame.get_height() < 300:
        return false
    return frame.save_png(output.path_join(filename)) == OK
