extends SceneTree
## Actual Godot screenshots: live scene, successful action events and a secret ending.
func _initialize() -> void:
    call_deferred("_render")

func _fail(reason: String) -> void:
    push_error("M34 narrator visual review: " + reason)
    quit(1)

func _render() -> void:
    NUS3DServices.ensure_scene_services(self)
    var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
    if packed == null:
        _fail("main scene unavailable")
        return
    var game: Node3D = packed.instantiate() as Node3D
    root.add_child(game)
    await process_frame
    await process_frame
    NUS3DServices.enter_test_playmode(game)
    var narrator: NUS3DCampusNarrator = game.get_node("CampusNarrator") as NUS3DCampusNarrator
    var player: UTownPlayer = game.get_node("Player") as UTownPlayer
    var chaos: NUS3DCampusPhysicsChaos = game.get_node("PhysicsChaos") as NUS3DCampusPhysicsChaos
    var life: UTownCampusLife = game.get_node("CampusLife") as UTownCampusLife
    var hud: CanvasLayer = game.get_node("HUD") as CanvasLayer
    if DisplayServer.get_name() == "headless":
        _fail("requires X11")
        return
    player.set_physics_process(false)
    player.movement_locked = false
    player.visible = false
    life.set_process(false)
    game.get_node("CampusAmbientActivities").set_process(false)
    for child in game.get_children():
        if child is CanvasLayer and child != hud and child != narrator:
            (child as CanvasLayer).visible = false
    hud.visible = true
    narrator.visible = true
    var ddl: Node = game.get_node_or_null("DDLStory")
    if ddl != null:
        ddl.set_process(false)
        var mission_layer: CanvasLayer = ddl.get("display_layer") as CanvasLayer
        if mission_layer != null:
            mission_layer.visible = false
    var centre: Vector3 = player.global_position
    var camera := Camera3D.new()
    camera.fov = 68.0
    game.add_child(camera)
    camera.make_current()
    camera.global_position = centre + Vector3(9.0, 7.0, 12.0)
    camera.look_at(centre + Vector3(0.0, 0.7, 0.0))
    var output: String = ProjectSettings.globalize_path("res://review_previews")
    if DirAccess.make_dir_recursive_absolute(output) != OK:
        _fail("could not create capture folder")
        return
    for value in chaos.props:
        var prop: Dictionary = value
        var body: RigidBody3D = prop["body"] as RigidBody3D
        if str(body.name) == "CampusPlasticChair":
            body.global_position = centre + Vector3(0.0, 0.55, -1.5)
        else:
            body.global_position = centre + Vector3(8.0, 0.6, 4.0)
    chaos.kick_cooldown = 0.0
    var key := InputEventKey.new()
    key.keycode = KEY_G
    key.pressed = true
    chaos._unhandled_input(key)
    if narrator.stage != NUS3DCampusNarrator.Stage.WITNESS:
        _fail("chair action did not open the visual case")
        return
    if not await _capture(narrator, output, "M34_CHAIR_CASE.png"):
        _fail("case capture failed")
        return
    var witness: Node3D
    for state_value in life.pedestrians:
        var state: Dictionary = state_value
        var actor: Node3D = state["node"] as Node3D
        actor.global_position = centre + Vector3(90.0, 0.0, 90.0)
        if witness == null and bool(state.get("ambient", false)):
            witness = actor
    if witness == null:
        _fail("ambient witness missing")
        return
    witness.global_position = centre + Vector3(1.0, 0.0, 0.0)
    life.talk_to_nearest()
    if not narrator.endings.has("chair"):
        _fail("secret ending was not triggered")
        return
    if not await _capture(narrator, output, "M34_SECRET_ENDING.png"):
        _fail("ending capture failed")
        return
    print("PASS: M34 narrator actual case and secret-ending viewport captures")
    game.queue_free()
    await process_frame
    quit(0)

func _capture(narrator: NUS3DCampusNarrator, output: String, filename: String) -> bool:
    # Keep the normal HUD, but hold the narrator timer during controlled capture.
    narrator.set_process(false)
    narrator._refresh_visibility()
    for _frame in range(4):
        await process_frame
    await RenderingServer.frame_post_draw
    if not narrator.panel.visible:
        return false
    var bounds: Rect2 = narrator.panel.get_global_rect()
    var screen: Rect2 = root.get_visible_rect()
    if not screen.encloses(bounds):
        return false
    var frame: Image = root.get_texture().get_image()
    return frame != null and not frame.is_empty() and frame.get_width() >= 400 and frame.save_png(output.path_join(filename)) == OK
