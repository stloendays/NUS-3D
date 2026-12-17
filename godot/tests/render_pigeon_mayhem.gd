extends SceneTree
## M30 visual review: capture the live procedural flock before and after the player scares it.

func _initialize() -> void:
    call_deferred("_render")


func _fail(reason: String) -> void:
    push_error("M30 pigeon visual review: " + reason)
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
    NUS3DServices.enter_test_playmode(game)
    var intro: Node = game.get_node_or_null("Intro")
    if intro != null:
        if intro.has_method("finish_intro"):
            intro.call("finish_intro")
        intro.set_process(false)
        intro.set_physics_process(false)
    await process_frame

    var player: UTownPlayer = game.get_node_or_null("Player") as UTownPlayer
    var hud: CanvasLayer = game.get_node_or_null("HUD") as CanvasLayer
    var pigeons: NUS3DPigeonMayhem = game.get_node_or_null("PigeonMayhem") as NUS3DPigeonMayhem
    var life: UTownCampusLife = game.get_node_or_null("CampusLife") as UTownCampusLife
    if player == null or hud == null or pigeons == null or life == null:
        _fail("player, HUD, pigeon controller or campus-life service is missing")
        return
    var problem: String = await preload("res://tests/dean_review.gd").new().run(game)
    if not problem.is_empty():
        _fail("Dean: " + problem)
        return
    if DisplayServer.get_name() == "headless":
        _fail("visual review requires an X11 display")
        return
    game.get_node("Attendance").panel.hide()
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
    camera.name = "M30_ReviewCamera"
    camera.fov = 62.0
    camera.far = 1200.0
    game.add_child(camera)
    camera.make_current()
    var output: String = ProjectSettings.globalize_path("res://review_previews")
    if DirAccess.make_dir_recursive_absolute(output) != OK:
        _fail("could not create review output directory")
        return

    var centre: Vector3 = player.global_position
    camera.global_position = centre + Vector3(0.0, 8.5, 21.0)
    camera.look_at(centre + Vector3(0.0, 0.45, 0.0), Vector3.UP)
    if not await _save_capture(output, "M30_PIGEON_FLOCK.png"):
        _fail("idle flock screenshot failed")
        return

    pigeons._scare_nearby_flock()
    for _frame in range(8):
        await process_frame
    if not await _save_capture(output, "M30_PIGEON_MAYHEM.png"):
        _fail("scattered flock screenshot failed")
        return

    print("PASS: M30 genuine Godot viewport captures for idle and startled pigeon flock")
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
