extends SceneTree
## M35: gameplay and layout checks; also saves live captures with a display.

func _initialize() -> void:
    call_deferred("_render")


func _fail(reason: String) -> void:
    push_error("M35 dean gameplay: " + reason)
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

    var problem: String = await preload("res://tests/dean_review.gd").new().run(game)
    if not problem.is_empty():
        _fail("Dean: " + problem)
        return
    game.queue_free()
    await process_frame
    quit(0)
