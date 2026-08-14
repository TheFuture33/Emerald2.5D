# Material Benchmark

This milestone locks the first shared material language for Emerald2.5D. It is a benchmark, not final environment art.

## Foundation stays fixed
- Orthographic camera: 47 degree pitch, 0 degree yaw, size 9.2.
- One original 16x16 metatile equals one world unit.
- One original sprite pixel equals 1/16 world unit.
- Original sprites use nearest filtering, keep source proportions, stay unshaded, and face the fixed camera.
- Hero 3D assets remain world-space and receive real lighting and shadows.

## Material language
- Use small authored pixel motifs rather than photographic microtextures.
- Nearest filtering is required for pixel-textured surfaces.
- Physical pixel size stays coherent; rectangular meshes use independent X/Y UV repeat rather than uniform stretching.
- Base colors stay restrained enough to survive lighting without becoming neon or washed out.
- Prefer high roughness for natural and painted surfaces; water is the main glossy exception.

## Benchmark values
- Grass roughness 0.94; dirt 0.96; plaster 0.92; wood 0.86; roof 0.90; foliage 0.95; stone 0.91.
- Water roughness 0.24 with only subtle emission; it must never read as glowing cyan.
- Lighting uses a warm key with a low-energy cool fill. Protect midtones and avoid clipped white surfaces.

## Rejected failure modes
- Huge stretched pixels caused by one uniform UV repeat value.
- Dense repeating noise or checker patterns that overpower silhouettes.
- Pixel textures wrapping around thin box side-faces and creating scanline artifacts.
- Excessively bright foliage, stone, grass, or water.
- Using material noise to hide weak geometry.

Future Hero House and Hero Tree work must inherit these rules, but their final geometry and authored textures are separate milestones.
