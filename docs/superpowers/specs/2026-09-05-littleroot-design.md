# Littleroot rebuild

Build a playable Godot 4 Littleroot environment replacing the old hero stages on `littleroot-rebuild`. Source of truth: the user's local pret/pokeemerald source, with source SHA256s recorded by an importer. Characters retain exact indexed pixel art converted only for transparent background; environment is newly authored 3D.

Fixed orthographic camera: 47 degrees pitch, zero yaw, no player/camera rotation. One source cell is one world X unit; world Z spacing is 1/sin(47 degrees), preserving square ground projection. Character sprites face camera with nearest filtering. Screen-pixel sprite size tracks source proportions. Movement is cardinal tile stepping, matching the current request for Emerald behavior over older free-diagonal experiments. Walking takes 16 frames at 60 Hz and running 8, pending source verification.

Import Littleroot Town and its five interior maps: dimensions, raw metatiles, collision/elevation, object events, warps, signs, and readable dialogue blocks. Retain source data separately from visual geometry. Use an explicit free-exploration test state (intro completed, temporary trucks hidden). Door warps use source destinations. Route 101 is outside the test and its boundary must be clearly identified. Do not claim a complete Emerald script interpreter or battle implementation.

Environment: warm ceramic roofs, ivory plaster, timber beams, turquoise glazing, green laboratory roof with roof vent, layered leafy trees with modeled branches, soft directional shadows, subtle wind, grassy ground and flowers positioned from source cells. Building entrances must align to source warp cells; geometry must not intrude into passable neighboring tiles. No generated raster art.

Controls: arrows/WASD, Shift run, E/Space/Enter interact, Tab map overview, F11 fullscreen, R return to town spawn. A modest readable HUD and dialogue box; UI must not expose importer internals. Focus loss clears movement.

Verification: compare imported values to source bytes, verify all door roundtrips and movement collision behavior using real production classes, boot/import Godot without errors, run rendered interaction smoke tests, inspect real screenshots and correct visual problems. Save checkpoints and report actual limitations. Launch the game visibly on the user's PC.
