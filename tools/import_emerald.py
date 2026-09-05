"""Import only Littleroot data and original actor PNGs from a pret/pokeemerald tree.

Usage: python tools/import_emerald.py PATH_TO_POKEEMERALD [OUTPUT_PROJECT]
No ROM, network, image conversion or third-party Python packages are required.
"""
import hashlib
import json
from pathlib import Path
import re
import struct
import sys

MAPS = ('LittlerootTown', 'LittlerootTown_BrendansHouse_1F',
        'LittlerootTown_BrendansHouse_2F', 'LittlerootTown_MaysHouse_1F',
        'LittlerootTown_MaysHouse_2F', 'LittlerootTown_ProfessorBirchsLab')
SPRITES = {'brendan_walking': 'brendan/walking.png',
           'brendan_running': 'brendan/running.png', 'may_walking': 'may/walking.png',
           'twin': 'twin.png', 'fat_man': 'fat_man.png', 'boy_2': 'boy_2.png',
           'mom': 'mom.png', 'prof_birch': 'prof_birch.png',
           'scientist_1': 'scientist_1.png'}


def parse_scripts(source):
    blocks = {}
    pattern = r'^([A-Za-z0-9_]+)::?\s*\n(.*?)(?=^[A-Za-z0-9_]+::?\s*$|\Z)'
    for label, body in re.findall(pattern, source, re.M | re.S):
        blocks[label] = body
    texts = {}
    for label, body in blocks.items():
        parts = re.findall(r'^\s*(?:\.string|string)\s+"(.*)"', body, re.M)
        if parts:
            text = ''.join(parts).replace('\\n', '\n').replace('\\l', '\n').replace('\\p', '\n\n')
            text = text.replace('\\"', '"').replace('$', '')
            texts[label] = text
    events = {}
    for label, body in blocks.items():
        match = re.search(r'\bmsgbox\s+([A-Za-z0-9_]+)', body)
        if match and match[1] in texts:
            events[label] = texts[match[1]]
    return texts, events


def import_source(source, output):
    source, output = Path(source), Path(output)
    files = {}

    def read(relative):
        data = (source / relative).read_bytes()
        files[relative] = hashlib.sha256(data).hexdigest()
        return data

    layouts = {v['id']: v for v in json.loads(read('data/layouts/layouts.json'))['layouts']}
    world = {'schema': 1, 'source': 'https://github.com/pret/pokeemerald',
             'test_state': 'Free exploration; intro complete; no story script VM',
             'maps': {}, 'ids': {}, 'texts': {}, 'events': {}}
    raw_outputs = {}
    for name in MAPS:
        original = json.loads(read(f'data/maps/{name}/map.json'))
        layout = layouts[original['layout']]
        blob = read(layout['blockdata_filepath'])
        count = layout['width'] * layout['height']
        if len(blob) != count * 2:
            raise ValueError(f'{name}: expected {count * 2} map bytes, got {len(blob)}')
        cells = list(struct.unpack('<' + 'H' * count, blob))
        text, events = parse_scripts(read(f'data/maps/{name}/scripts.inc').decode('utf-8'))
        world['texts'].update(text)
        world['events'].update(events)
        world['maps'][name] = {'id': original['id'], 'width': layout['width'],
            'height': layout['height'], 'cells': cells, 'objects': original['object_events'],
            'warps': original['warp_events'], 'signs': original['bg_events'],
            'triggers': original['coord_events'], 'connections': original.get('connections', []),
            'allow_running': original['allow_running'], 'source_layout': layout['blockdata_filepath']}
        world['ids'][original['id']] = name
        raw_outputs[f'data/raw/{name}.bin'] = blob
        raw_outputs[f'data/raw/{name}.json'] = json.dumps(original, ensure_ascii=False, indent=2).encode('utf-8')
    for name, record in world['maps'].items():
        for warp in record['warps']:
            dest = world['maps'][world['ids'][warp['dest_map']]]
            index = int(warp['dest_warp_id'])
            if not 0 <= index < len(dest['warps']):
                raise ValueError(f'{name}: invalid warp destination {warp}')
    for name, relative in SPRITES.items():
        raw_outputs[f'assets/sprites/{name}.png'] = read('graphics/object_events/pics/people/' + relative)
    for family in ('primary/general', 'primary/building', 'secondary/petalburg',
                   'secondary/brendans_mays_house', 'secondary/lab'):
        relative = f'data/tilesets/{family}/metatile_attributes.bin'
        attributes = read(relative)
        ids = struct.unpack('<' + 'H' * (len(attributes) // 2), attributes)
        world.setdefault('behaviors', {})[family] = [v & 255 for v in ids]
    world['sprite_files'] = {name: f'res://assets/sprites/{name}.png' for name in SPRITES}
    raw_outputs['data/world.json'] = json.dumps(world, ensure_ascii=False, separators=(',', ':')).encode('utf-8')
    raw_outputs['data/provenance.json'] = json.dumps({'upstream': world['source'],
        'snapshot': 'Imported from user-provided local decompilation; hashes identify exact files.',
        'files': dict(sorted(files.items()))}, indent=2).encode('utf-8')
    for relative, content in raw_outputs.items():
        destination = output / relative
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_bytes(content)
    print(f'Imported {len(MAPS)} maps, {len(SPRITES)} unmodified sprites, {len(files)} source hashes.')


if __name__ == '__main__':
    if len(sys.argv) not in (2, 3):
        raise SystemExit('Usage: import_emerald.py POKEEMERALD [PROJECT]')
    try:
        import_source(sys.argv[1], sys.argv[2] if len(sys.argv) == 3 else Path(__file__).resolve().parents[1])
    except (OSError, ValueError, KeyError) as error:
        raise SystemExit(f'Import failed: {error}')
