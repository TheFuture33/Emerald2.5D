extends SceneTree

var failed := false

func _init() -> void:
    call_deferred("_run")

func _check(condition: bool, label: String) -> void:
    print(label + "=" + ("PASS" if condition else "FAIL"))
    if not condition:
        failed = true

func _run() -> void:
    var packed := load("res://scenes/material_benchmark.tscn") as PackedScene
    _check(packed != null, "scene loads")
    if packed == null:
        quit(1)
        return
    var scene := packed.instantiate()
    root.add_child(scene)
    await process_frame
    await process_frame
    var camera := scene.get_node_or_null("BenchmarkCamera") as Camera3D
    _check(camera != null, "camera exists")
    if camera != null:
        _check(camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "camera orthographic")
        _check(abs(camera.size - 9.2) < 0.001, "ortho size locked")
    _check(scene.get_node_or_null("MaterialCourtyard/GrassGround") != null, "grass swatch")
    _check(scene.get_node_or_null("MaterialCourtyard/DirtPath") != null, "dirt swatch")
    _check(scene.get_node_or_null("ArchitectureSwatch/PlasterWall") != null, "plaster swatch")
    _check(scene.get_node_or_null("ArchitectureSwatch/WoodBeamTop") != null, "wood swatch")
    _check(scene.get_node_or_null("ArchitectureSwatch/RoofSlope") != null, "roof swatch")
    _check(scene.get_node_or_null("FoliageSwatch/LeafTop") != null, "foliage swatch")
    _check(scene.get_node_or_null("WaterSwatch/WaterSurface") != null, "water swatch")
    var sprite := scene.get_node_or_null("BrendanScaleReference/OriginalBrendan") as Sprite3D
    _check(sprite != null, "Brendan sprite")
    if sprite != null:
        _check(sprite.billboard == BaseMaterial3D.BILLBOARD_ENABLED, "sprite camera-facing")
        _check(abs(sprite.pixel_size - (1.0 / 16.0)) < 0.0001, "sprite source scale")
    var grass := scene.get_node_or_null("MaterialCourtyard/GrassGround") as MeshInstance3D
    _check(grass != null, "grass mesh")
    if grass != null:
        var material := grass.material_override as StandardMaterial3D
        _check(material != null, "grass material")
        if material != null:
            _check(material.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST, "nearest material filtering")
    print("MATERIAL_BENCHMARK=" + ("PASS" if not failed else "FAIL"))
    scene.queue_free()
    quit(1 if failed else 0)
