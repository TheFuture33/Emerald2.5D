# Hero House

The first authored 3D hero asset establishes how Emerald architecture is translated into the hybrid world.

## Non-negotiable inheritance
- Camera stays orthographic: 47 degree pitch, 0 degree yaw, size 9.2.
- Ground X/Z scale stays 1 original 16x16 metatile = 1 world unit.
- Brendan and other source sprites preserve original proportions and face the fixed camera.
- Materials inherit the Material Benchmark: nearest-filtered authored pixel motifs, high roughness, restrained color.

## Vertical screen compensation
A camera-facing sprite keeps 100% of its visual height. A world-space vertical object does not: at 47 degrees, world Y projects at roughly cos(47°) = 0.682 of its authored height.

For 3D objects designed to match an intended sprite-relative screen height, use approximately:

`vertical world height = intended screen-relative height x 1.466`

This is an authoring rule, not a camera change. It applies to architecture, trees, large props and other 3D objects when comparing their apparent height against original sprites.

## House language locked by this milestone
- The original sprite is a design reference, never a flat facade pasted on a box.
- Main roof is one continuous authored 3D shell with an intentionally short rear slope and dominant Emerald-like front slope.
- Roof pixel pattern provides color rhythm; physical course lips provide the actual depth cues and shadows.
- Eaves, fascia, ridge, posts, window recess, glass, mullion, door, panels, threshold and step are separate physical layers.
- Warm wood inlays prevent the dark structural frame from becoming visually dead.
- Plaster texture stays sparse; detail may not be used to hide weak geometry.

## Rejected during iteration
- Two independent roof planes: visually disconnected and easy to break.
- Large rear roof plane: dominated the silhouette like a second billboard.
- Dense horizontal roof noise: read as scanlines.
- Oversized tile joints: read as a barcode.
- Literal uncorrected world-Y scale: made 3D buildings look crushed beside camera-facing sprites.

Checkpoint 04 is the accepted v9 render. Future architecture may improve asset-specific detail, but must preserve these shared rules unless a dedicated foundation change is intentionally approved.
