extends SceneTree
## M29 contract: scheduled events rotate their absurd campus copy without changing rewards or controls.

func _initialize() -> void:
    call_deferred("_run")


func _fail(reason: String) -> void:
    push_error("M29 campus chaos: " + reason)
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
    var events: NUS3DCampusEventDirector = game.get_node_or_null("CampusEvents") as NUS3DCampusEventDirector
    if events == null:
        _fail("M28 campus event director is unavailable")
        return

    seed(29029)
    var event_ids: Array[String] = ["lunch_rush", "rain_shelter", "evening_picnic"]
    for event_id in event_ids:
        events.current_event_id = event_id
        var announcements: Dictionary = {}
        var progress_lines: Dictionary = {}
        for index in range(18):
            var announcement: String = events._event_announcement()
            if announcement.is_empty():
                _fail(event_id + " produced an empty announcement")
                return
            announcements[announcement] = true
            events.event_progress = 1
            var progress: String = events._progress_message()
            if progress.is_empty():
                _fail(event_id + " produced an empty progress line")
                return
            progress_lines[progress] = true
        if announcements.size() < 2:
            _fail(event_id + " did not rotate its announcement copy")
            return
        if progress_lines.size() < 2:
            _fail(event_id + " did not rotate its progress copy")
            return

    var taglines: Dictionary = {}
    for index in range(18):
        var tagline: String = events._completion_tagline()
        if tagline.is_empty():
            _fail("completion tagline was empty")
            return
        taglines[tagline] = true
    if taglines.size() < 2:
        _fail("completion taglines did not rotate")
        return

    game.queue_free()
    await process_frame
    print("PASS: M29 absurd event copy rotates across all three campus events and completion")
    quit(0)
