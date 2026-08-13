# Visual Rebuild — Source Audit

## Preserved decompilation source

The rebuild uses `local_assets/source/` as read-only reference data.

- Littleroot layout: `map.bin` + `border.bin`
- Primary tileset: General tiles, metatiles, attributes and palettes
- Secondary tileset: Petalburg tiles, metatiles, attributes and palettes
- Animated source tiles: flower, water, waterfall and water-edge frames
- Player reference: Brendan walking sprite sheet

## Verified Littleroot metrics

- Layout: 20 × 20 metatiles
- Native reconstructed image: 320 × 320 px
- Unique metatiles used: 63
- Collision cells: 268 passable, 132 blocked
- Source reconstruction is generated, never hand-copied

## Milestone 01 quality gate

`tools/reference/extract_littleroot.gd` must rebuild the exact 2D reference from decompilation data without relying on any old prototype asset.

Generated working references stay in `local_assets/reference_pack/`; the milestone checkpoint is `captures/checkpoints/01_source_reference.png`.

## Next step

Before creating a new house or tree, establish the hero-scene camera, grid scale and player-to-building proportions directly from this reference. This prevents us from polishing assets at the wrong scale or angle again.
