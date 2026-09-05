"""Integration contracts: imported data must agree with decompilation bytes."""
import hashlib
import json
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path(os.environ.get('EMERALD_SOURCE', ROOT.parent / 'source'))


class ImportContracts(unittest.TestCase):
    def run_import(self, source, output):
        return subprocess.run([sys.executable, str(ROOT / 'tools/import_emerald.py'),
                               str(source), str(output)], capture_output=True, text=True)

    def test_all_source_cells_and_warps_survive_import(self):
        with tempfile.TemporaryDirectory() as folder:
            result = self.run_import(SOURCE, folder)
            self.assertEqual(result.returncode, 0, result.stderr)
            world = json.loads((Path(folder) / 'data/world.json').read_text())
            self.assertEqual(len(world['maps']), 6)
            for name, record in world['maps'].items():
                original = json.loads((SOURCE / 'data/maps' / name / 'map.json').read_text())
                source_bytes = (SOURCE / record['source_layout']).read_bytes()
                values = struct.unpack('<' + 'H' * (len(source_bytes) // 2), source_bytes)
                self.assertEqual(record['cells'], list(values))
                self.assertEqual(record['warps'], original['warp_events'])
                self.assertEqual(record['objects'], original['object_events'])
            town = world['maps']['LittlerootTown']
            self.assertEqual((town['width'], town['height']), (20, 20))
            self.assertEqual(sum(((v >> 10) & 3) == 0 for v in town['cells']), 268)
            for name, record in world['maps'].items():
                for warp in record['warps']:
                    destination = world['ids'][warp['dest_map']]
                    target = world['maps'][destination]['warps'][int(warp['dest_warp_id'])]
                    self.assertEqual(target['dest_map'], record['id'])

    def test_original_sprite_bytes_are_unchanged(self):
        with tempfile.TemporaryDirectory() as folder:
            result = self.run_import(SOURCE, folder)
            self.assertEqual(result.returncode, 0, result.stderr)
            original = SOURCE / 'graphics/object_events/pics/people/brendan/walking.png'
            imported = Path(folder) / 'assets/sprites/brendan_walking.png'
            self.assertEqual(imported.read_bytes(), original.read_bytes())
            manifest = json.loads((Path(folder) / 'data/provenance.json').read_text())
            self.assertEqual(manifest['files'][str(original.relative_to(SOURCE)).replace('\\', '/')],
                             hashlib.sha256(original.read_bytes()).hexdigest())

    def test_missing_source_fails_without_partial_world(self):
        with tempfile.TemporaryDirectory() as folder:
            result = self.run_import(Path(folder) / 'absent', Path(folder) / 'out')
            self.assertNotEqual(result.returncode, 0)
            self.assertFalse((Path(folder) / 'out/data/world.json').exists())


if __name__ == '__main__':
    unittest.main()
