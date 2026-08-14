extends SceneTree

var failed := false

func _init() -> void:
    call_deferred("_run")

func _check(condition: bool, label: String) -> void:
    print(label + "=" + ("PASS" if condition else "FAIL"))
    if not condition:
        failed = true

func _run() -> void:
    var packed := load("res://scenes/hero_tree_polish_stage.tscn") as PackedScene
    _check(packed != null, "scene loads")
    if packed == null:
        quit(1)
        return
    var scene := packed.instantiate()
    root.add_child(scene)
    await process_frame
    await process_frame

    var camera := scene.get_node_or_null("HeroTreeCamera") as Camera3D
    _check(camera != null, "camera exists")
    if camera != null:
        _check(camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "camera orthographic")
        _check(abs(camera.size - 9.2) < 0.001, "ortho size locked")
    var tree := scene.get_node_or_null("HeroTreePolished") as Node3D
    _check(tree != null, "polished tree exists")
    if tree != null:
        _check(abs(tree.scale.y - 1.466) < 0.001, "vertical compensation root")
        _check(str(tree.get_meta("style", "")) == "organic_stylized_hoenn", "style metadata")

    _check(scene.get_node_or_null("HeroTreePolished/TrunkBase") != null, "tapered trunk base")
    _check(scene.get_node_or_null("HeroTreePolished/BranchLeft") != null, "left branch skeleton")
    _check(scene.get_node_or_null("HeroTreePolished/BranchRight") != null, "right branch skeleton")
    _check(scene.get_node_or_null("HeroTreePolished/BranchFront") != null, "front branch skeleton")

    var cloud := scene.get_node_or_null("HeroTreePolished/LeafCloud") as MultiMeshInstance3D
    _check(cloud != null, "leaf cloud exists")
    if cloud != null and cloud.multimesh != null:
        _check(cloud.multimesh.instance_count >= 500, "500 plus 3D leaves")
        _check(cloud.multimesh.use_colors, "per-leaf color variation")
        _check(cloud.multimesh.mesh != null, "leaf mesh valid")

    var core_count := 0
    if tree != null:
        for child in tree.get_children():
            if str(child.name).begins_with("Foliage_Core"):
                core_count += 1
    _check(core_count >= 8, "volumetric inner canopy")
    var sprite := scene.get_node_or_null("BrendanScaleReference/OriginalBrendan") as Sprite3D
    _check(sprite != null, "Brendan reference")
    if sprite != null:
        _check(sprite.billboard == BaseMaterial3D.BILLBOARD_ENABLED, "sprite camera-facing")
        _check(abs(sprite.pixel_size - (1.0 / 16.0)) < 0.0001, "sprite source scale")

    print("HERO_TREE_POLISH=" + ("PASS" if not failed else "FAIL"))
    scene.queue_free()
    quit(1 if failed else 0)
