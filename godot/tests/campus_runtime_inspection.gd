extends SceneTree
## M33: actual scene inspection with checkpoint images and structured findings.
## Teleport between inspection checkpoints; collision probes use the real physics world.
const OUTPUT = "res://review_previews/m33"
const MIN_SCREEN_COLORS: int = 8
var findings: Array[Dictionary] = []
var screenshots: Array[Dictionary] = []
var failures: int = 0
var warnings: int = 0
var output: String
var game: Node3D
var player: UTownPlayer
var life: UTownCampusLife
var world: UTownWorld
var hud: CanvasLayer

func _initialize() -> void:
    call_deferred("_run")

func _check(id: String, passed: bool, evidence: Dictionary = {}, severity: String = "error") -> void:
    var status: String = "pass" if passed else ("warning" if severity == "warning" else "fail")
    findings.append({"id": id, "status": status, "evidence": evidence})
    if status == "fail":
        failures += 1
    elif status == "warning":
        warnings += 1
    print("M33 %s %s %s" % [status.to_upper(), id, JSON.stringify(evidence)])

func _finish() -> void:
    var out := FileAccess.open(output.path_join("inspection.json"), FileAccess.WRITE)
    if out == null:
        push_error("M33 could not write inspection report")
        quit(2)
        return
    out.store_string(JSON.stringify({
        "schema_version": 1, "result": "pass" if failures == 0 else "fail",
        "failure_count": failures, "warning_count": warnings,
        "findings": findings, "screenshots": screenshots,
        "scope": "sampled real viewport, physics and runtime state; not exhaustive gameplay"
    }, "  ") + "\n")
    out.close()
    print("NUS3D_M33_INSPECTION: %d failures, %d warnings, %d screenshots" % [failures, warnings, screenshots.size()])
    quit(0 if failures == 0 else 1)

func _finite(p: Vector3) -> bool:
    return is_finite(p.x) and is_finite(p.y) and is_finite(p.z)

func _point(p: Vector3) -> Array:
    return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]

func _ground(id: String, p: Vector3) -> void:
    var query := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p - Vector3.UP * 5.0)
    query.exclude = [player.get_rid()]
    query.collide_with_areas = false
    var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        _check(id + ".ground", false, {"position": _point(p), "reason": "no floor collider"})
        return
    var normal: Vector3 = hit["normal"]
    var at: Vector3 = hit["position"]
    _check(id + ".ground", normal.y >= 0.65 and absf(at.y - p.y) <= 2.5,
        {"position": _point(p), "hit": _point(at), "normal_y": normal.y})

func _capture(id: String) -> void:
    for _i in range(3):
        await process_frame
    await RenderingServer.frame_post_draw
    var frame: Image = root.get_texture().get_image()
    if frame == null or frame.is_empty():
        _check("image." + id, false, {"reason": "empty viewport"})
        return
    var colors: Dictionary = {}
    for y in range(1, 12):
        for x in range(1, 20):
            var color: Color = frame.get_pixel(int(x * frame.get_width() / 20.0), int(y * frame.get_height() / 12.0))
            colors[color.to_html(false)] = true
    var filename: String = id + ".png"
    var saved: bool = frame.save_png(output.path_join(filename)) == OK
    screenshots.append({"file": filename, "width": frame.get_width(), "height": frame.get_height(), "sample_colors": colors.size()})
    _check("image." + id, saved and frame.get_width() >= 400 and frame.get_height() >= 300 and colors.size() >= MIN_SCREEN_COLORS,
        {"saved": saved, "sample_colors": colors.size()})

func _ui_bounds(id: String, control: Control) -> void:
    if control == null:
        _check("ui." + id, false, {"reason": "control missing"})
        return
    if not control.is_visible_in_tree():
        _check("ui." + id, false, {"reason": "control hidden"})
        return
    var rect: Rect2 = control.get_global_rect()
    var screen: Rect2 = root.get_visible_rect()
    var within: bool = screen.grow(3.0).encloses(rect) and rect.size.x > 0.0 and rect.size.y > 0.0
    _check("ui." + id + ".bounds", within,
        {"position": [rect.position.x, rect.position.y], "size": [rect.size.x, rect.size.y],
         "viewport": [screen.size.x, screen.size.y]}, "warning")
    var required: Vector2 = control.get_combined_minimum_size()
    _check("ui." + id + ".minimum_size", rect.size.x + 3.0 >= required.x and rect.size.y + 3.0 >= required.y,
        {"minimum": [required.x, required.y], "actual": [rect.size.x, rect.size.y]}, "warning")

func _key(code: Key) -> InputEventKey:
    var event := InputEventKey.new()
    event.keycode = code
    event.pressed = true
    return event

func _run() -> void:
    output = ProjectSettings.globalize_path(OUTPUT)
    if DirAccess.make_dir_recursive_absolute(output) != OK:
        push_error("M33 cannot create inspection directory")
        quit(2)
        return
    if DisplayServer.get_name() == "headless":
        _check("display", false, {"reason": "real viewport requires display"})
        _finish()
        return
    seed(3301)
    NUS3DServices.ensure_scene_services(self)
    var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
    if packed == null:
        _check("scene", false)
        _finish()
        return
    game = packed.instantiate() as Node3D
    root.add_child(game)
    await process_frame
    await process_frame
    NUS3DServices.enter_test_playmode(game)
    player = game.get_node_or_null("Player") as UTownPlayer
    life = game.get_node_or_null("CampusLife") as UTownCampusLife
    world = game.get_node_or_null("World") as UTownWorld
    hud = game.get_node_or_null("HUD") as CanvasLayer
    if player == null or life == null or world == null or hud == null:
        _check("scene.controllers", false)
        _finish()
        return
    _check("scene.controllers", true)
    player.set_physics_process(false)
    player.camera.make_current()
    player.movement_locked = false
    await physics_frame

    var initial: Dictionary = {}
    var story: int = 0
    var ambient: int = 0
    var valid: int = 0
    for state in life.pedestrians:
        var actor: Node3D = state.get("node") as Node3D
        if actor != null and is_instance_valid(actor) and _finite(actor.global_position):
            initial[actor.get_instance_id()] = actor.global_position
            valid += 1
        if bool(state.get("ambient", false)):
            ambient += 1
        else:
            story += 1
    _check("npc.roster", story == 6 and ambient == 18 and valid == 24, {"story": story, "ambient": ambient, "valid": valid})
    for _i in range(45):
        await process_frame
    var moving: int = 0
    var invalid: int = 0
    for state in life.pedestrians:
        var actor: Node3D = state.get("node") as Node3D
        if actor == null or not is_instance_valid(actor) or not _finite(actor.global_position):
            invalid += 1
            continue
        if actor.global_position.y < -12.0:
            invalid += 1
        var before: Vector3 = initial.get(actor.get_instance_id(), actor.global_position)
        if Vector2(before.x, before.z).distance_to(Vector2(actor.global_position.x, actor.global_position.z)) >= 0.08:
            moving += 1
    _check("npc.motion", moving > 0 and invalid == 0, {"moving": moving, "invalid": invalid, "sample_frames": 45})

    var mesh := game.get_node_or_null("KentRidgeExpansion/KentRidgeContinuousTerrain_Visual/TerrainSurface") as MeshInstance3D
    var terrain_root: Node = game.get_node_or_null("KentRidgeExpansion/KentRidgeContinuousTerrain_Visual")
    var cells: int = int(terrain_root.get_meta("grid_cells", 0)) if terrain_root != null else 0
    _check("terrain.continuous_mesh", mesh != null and mesh.mesh != null and cells > 0 and cells <= KentRidgeTerrainMesh.MAX_CELLS,
        {"cells": cells, "budget": KentRidgeTerrainMesh.MAX_CELLS,
        "step_m": terrain_root.get_meta("grid_step_m", 0.0) if terrain_root != null else 0.0})

    var keys: Array[String] = ["GREEN", "ERC", "SRC", "PLAZA"]
    for id in keys:
        if not life.entry_positions.has(id):
            _check("checkpoint." + id, false, {"reason": "missing waypoint"})
            continue
        var point: Vector3 = life.entry_positions[id]
        player.global_position = point + Vector3.UP * 0.18
        player.rotation.y = 0.45 if id != "GREEN" else 0.0
        player.head.rotation = Vector3(-0.10, 0.0, 0.0)
        await physics_frame
        _ground(id, point)
        if id == "GREEN":
            _check("collision.player_floor_sweep", player.test_move(player.global_transform, Vector3.DOWN * 1.0),
                {"probe_m": 1.0, "position": _point(player.global_position)})
        await _capture("outdoor_" + id.to_lower())

    var room_ids: Array[String] = ["ERC", "SRC", "CREATE_TOWER", "UTR_N", "UTR_S", "TEMBUSU", "CAPT"]
    for id in room_ids:
        var room: Node3D = life.interiors.get(id) as Node3D
        _check("interior." + id + ".exists", room != null and is_instance_valid(room) and room.get_child_count() > 0)
        if room == null:
            continue
        var before: Vector3 = player.global_position
        var entered: bool = life.enter_interior(id)
        _check("interior." + id + ".enter", entered and life.interior_active and life.active_interior == id)
        if entered:
            await physics_frame
            _ground("interior." + id, player.global_position)
            if id in ["ERC", "SRC"]:
                await _capture("interior_" + id.to_lower())
            life.exit_interior()
            _check("interior." + id + ".exit", not life.interior_active and player.global_position.distance_to(before) < 0.1)

    player.reset_player()
    player.set_physics_process(false)
    player.camera.make_current()
    var help := hud.get_node_or_null("Help") as Label
    var minimap := hud.get_node_or_null("Minimap") as Control
    if help == null or minimap == null:
        _check("ui.controls", false)
    else:
        var map_before: bool = minimap.visible
        hud.call("_unhandled_input", _key(KEY_M))
        _check("ui.map_toggle", minimap.visible != map_before)
        hud.call("_unhandled_input", _key(KEY_M))
        if not help.visible:
            hud.call("_unhandled_input", _key(KEY_F1))
        _check("ui.help", help.visible and not help.text.is_empty())
        await _capture("hud_desktop")
        _ui_bounds("desktop_help", help)
        _ui_bounds("desktop_action_rail", hud.get_node_or_null("ActionRail") as Control)
        root.content_scale_size = Vector2i(960, 540)
        root.size = Vector2i(960, 540)
        await process_frame
        await process_frame
        hud.call("_update_compact_layout")
        var lang := root.get_node_or_null("GameLanguage") as NUS3DGameLanguage
        if lang != null:
            lang.save_path = "user://m33-inspection-language.cfg"
            lang.set_locale("zh")
            _check("ui.chinese_help", help.text.contains("移动"))
        await _capture("hud_compact_zh")
        _ui_bounds("compact_help", help)
        _ui_bounds("compact_action_rail", hud.get_node_or_null("ActionRail") as Control)
    _finish()
