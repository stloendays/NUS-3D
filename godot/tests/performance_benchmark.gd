extends SceneTree
## M32 benchmark: measure the real integrated campus scene under the CI software renderer.

const WARMUP_FRAMES: int = 45
const SAMPLE_FRAMES: int = 180
const MIN_AVERAGE_FPS: float = 4.0
const MAX_P95_FRAME_MS: float = 1000.0
const MAX_MEMORY_MB: float = 3072.0
const MAX_NODE_COUNT: int = 50000


func _initialize() -> void:
    call_deferred("_run")


func _fail(reason: String) -> void:
    push_error("M32 performance benchmark: " + reason)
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

    var intro: Node = game.get_node_or_null("Intro")
    if intro != null:
        if intro.has_method("finish_intro"):
            intro.call("finish_intro")
        intro.set_process(false)
        intro.set_physics_process(false)

    for _frame in range(WARMUP_FRAMES):
        await process_frame

    var frame_times: Array[float] = []
    var peak_memory_mb: float = 0.0
    var peak_node_count: int = 0
    var peak_render_objects: int = 0
    var started_usec: int = Time.get_ticks_usec()
    var previous_usec: int = started_usec

    for _frame in range(SAMPLE_FRAMES):
        await process_frame
        var now_usec: int = Time.get_ticks_usec()
        frame_times.append(maxf(0.0, float(now_usec - previous_usec) / 1000.0))
        previous_usec = now_usec

        var memory_mb: float = float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0
        var node_count: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
        var render_objects: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
        peak_memory_mb = maxf(peak_memory_mb, memory_mb)
        peak_node_count = maxi(peak_node_count, node_count)
        peak_render_objects = maxi(peak_render_objects, render_objects)

    var elapsed_seconds: float = float(previous_usec - started_usec) / 1000000.0
    var total_frame_ms: float = 0.0
    var max_frame_ms: float = 0.0
    for frame_ms in frame_times:
        total_frame_ms += frame_ms
        max_frame_ms = maxf(max_frame_ms, frame_ms)

    frame_times.sort()
    var average_frame_ms: float = total_frame_ms / float(frame_times.size())
    var average_fps: float = 1000.0 / maxf(average_frame_ms, 0.001)
    var p50_frame_ms: float = frame_times[int(floor(float(frame_times.size() - 1) * 0.50))]
    var p95_frame_ms: float = frame_times[int(floor(float(frame_times.size() - 1) * 0.95))]

    var report := {
        "schema_version": 1,
        "scene": "res://scenes/main.tscn",
        "renderer": "opengl3 / Mesa software renderer",
        "warmup_frames": WARMUP_FRAMES,
        "sample_frames": SAMPLE_FRAMES,
        "elapsed_seconds": snappedf(elapsed_seconds, 0.01),
        "average_fps": snappedf(average_fps, 0.01),
        "frame_time_ms": {
            "p50": snappedf(p50_frame_ms, 0.01),
            "p95": snappedf(p95_frame_ms, 0.01),
            "max": snappedf(max_frame_ms, 0.01)
        },
        "peak_memory_mb": snappedf(peak_memory_mb, 0.1),
        "peak_node_count": peak_node_count,
        "peak_render_objects": peak_render_objects,
        "budgets": {
            "minimum_average_fps": MIN_AVERAGE_FPS,
            "maximum_p95_frame_ms": MAX_P95_FRAME_MS,
            "maximum_memory_mb": MAX_MEMORY_MB,
            "maximum_node_count": MAX_NODE_COUNT
        }
    }

    var output_dir: String = ProjectSettings.globalize_path("res://review_previews")
    DirAccess.make_dir_recursive_absolute(output_dir)
    var output_path: String = output_dir.path_join("performance.json")
    var output_file := FileAccess.open(output_path, FileAccess.WRITE)
    if output_file == null:
        _fail("could not write performance report")
        return
    output_file.store_string(JSON.stringify(report, "\t"))
    output_file.close()

    print("M32 PERFORMANCE: avg %.2f FPS | p95 %.2f ms | peak %.1f MB | %d nodes" % [
        average_fps, p95_frame_ms, peak_memory_mb, peak_node_count
    ])

    if average_fps < MIN_AVERAGE_FPS:
        _fail("average FPS %.2f fell below %.2f" % [average_fps, MIN_AVERAGE_FPS])
        return
    if p95_frame_ms > MAX_P95_FRAME_MS:
        _fail("p95 frame time %.2f ms exceeded %.2f ms" % [p95_frame_ms, MAX_P95_FRAME_MS])
        return
    if peak_memory_mb > MAX_MEMORY_MB:
        _fail("peak memory %.1f MB exceeded %.1f MB" % [peak_memory_mb, MAX_MEMORY_MB])
        return
    if peak_node_count > MAX_NODE_COUNT:
        _fail("node count %d exceeded %d" % [peak_node_count, MAX_NODE_COUNT])
        return

    print("PASS: M32 integrated-scene performance and resource budgets")
    game.queue_free()
    await process_frame
    quit(0)
