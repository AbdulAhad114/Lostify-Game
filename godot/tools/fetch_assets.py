"""Downloads the CC0 photo-scanned materials and sky the realism scene uses,
from Poly Haven (https://polyhaven.com, all assets CC0).

    python3 -I godot/tools/fetch_assets.py

Writes godot/assets/pbr/<slot>/{diff,nor,arm}.jpg, godot/assets/hdri/sky.hdr
and godot/assets/CREDITS.md. Slots already downloaded are skipped.
Each slot lists preferred asset ids first, then search words as a fallback,
so a renamed asset doesn't break the build."""
import io, json, os, sys, urllib.request

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets')
API = 'https://api.polyhaven.com'
UA = {'User-Agent': 'PaperSea-asset-fetch/1.0'}

SLOTS = {
    # slot: (preferred ids, fallback words, resolution)
    'asphalt': (['asphalt_02', 'asphalt_04', 'asphalt_track', 'rough_asphalt'], ['asphalt'], '2k'),
    'concrete': (['concrete_floor_worn_001', 'concrete_floor_02', 'concrete_floor_01'], ['concrete floor', 'concrete'], '1k'),
    'curb': (['concrete_wall_008', 'concrete_wall_006', 'concrete_wall_004', 'concrete_wall_003'], ['concrete wall', 'concrete'], '1k'),
    'paver': (['concrete_pavers', 'paving_stones', 'concrete_tiles', 'patterned_paving'], ['paving', 'pavers', 'tiles'], '1k'),
    'brick': (['red_brick_03', 'red_brick', 'brick_wall_006', 'brick_wall_02'], ['brick'], '1k'),
    'metal': (['rusty_metal_02', 'rusty_metal_03', 'rusty_metal', 'rust_coarse_01'], ['rust'], '1k'),
    'soil': (['brown_mud_02', 'brown_mud', 'forest_ground_04', 'dirt_floor'], ['mud', 'dirt', 'soil'], '1k'),
    'rock': (['rock_face', 'rock_04', 'rock_wall_08', 'gray_rocks'], ['rock'], '1k'),
    # Chapter 1: houses, lane, shed, culvert
    'brick2': (['brick_wall_006', 'brick_wall_02', 'red_brick', 'brick_wall_005'], ['brick wall'], '1k'),
    'plaster': (['painted_plaster_wall', 'plastered_wall', 'beige_wall_001', 'plastered_wall_02'], ['plaster', 'stucco'], '1k'),
    'roof': (['roof_tiles_14', 'clay_roof_tiles', 'roof_tiles', 'slate_roof_tiles'], ['roof'], '1k'),
    'wood': (['weathered_planks', 'wood_planks', 'old_planks_02', 'wood_planks_grey'], ['planks', 'wood'], '1k'),
    'corrugated': (['corrugated_iron', 'corrugated_iron_02', 'corrugated_iron_03'], ['corrugated'], '1k'),
    'cobble': (['cobblestone_floor_001', 'cobblestone_05', 'cobblestone_floor_03', 'cobblestone_pavement'], ['cobble', 'sett'], '1k'),
    'stone_wall': (['stone_wall', 'stone_brick_wall_001', 'castle_wall_slates', 'stone_wall_04'], ['stone wall', 'masonry'], '1k'),
    # Chapter 2's mountains and desert town, Chapter 3's ice and forest
    'grass_rock': (['aerial_grass_rock', 'grass_path_2'], ['grass rock'], '1k'),
    'snow': (['snow_02', 'snow_01', 'snow_floor'], ['snow'], '1k'),
    'sand': (['aerial_sand', 'sand_01', 'dense_sand'], ['sand'], '1k'),
    'forest_floor': (['forest_floor', 'forest_ground_04', 'forest_leaves_02'], ['forest'], '1k'),
    'stucco': (['beige_wall_001', 'white_stucco', 'clay_plaster'], ['stucco', 'plaster'], '1k'),
    'sandstone': (['large_sandstone_blocks_01', 'sandstone_blocks_05', 'large_sandstone_blocks'], ['sandstone'], '1k'),
    'mossy_wall': (['mossy_stone_wall', 'mossy_brick', 'stone_wall'], ['mossy'], '1k'),
    'paving': (['granite_tile', 'large_grey_tiles', 'stone_tiles'], ['tile'], '1k'),
    'palm_bark': (['palm_tree_bark', 'palm_bark'], ['palm'], '1k'),
    'pine_bark': (['pine_bark', 'knotted_pine_bark', 'bark_brown_02'], ['bark'], '1k'),
    'black_sand': (['coast_sand_05', 'coast_sand_01', 'damp_beach_sand'], ['beach'], '1k'),
}
HDRI = (['overcast_soil_puresky', 'kloofendal_overcast_puresky', 'cloudy_vondelpark', 'overcast_sky'], ['overcast'], '2k')
# Chapter 2's dawn after the storm
DAWN = (['belfast_sunset_puresky', 'kloppenheim_06_puresky', 'industrial_sunset_puresky'], ['sunset', 'sunrise'], '2k')


def get(url):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read()


def get_json(url):
    return json.loads(get(url))


def pick(kind, prefs, words):
    catalogue = get_json(f'{API}/assets?t={kind}')
    for pid in prefs:
        if pid in catalogue:
            return pid, catalogue[pid]
    best = None
    for aid, info in catalogue.items():
        hay = ' '.join([aid, info.get('name', '')] + info.get('tags', []) + info.get('categories', [])).lower()
        if any(w in hay for w in words):
            if best is None or info.get('download_count', 0) > best[1].get('download_count', 0):
                best = (aid, info)
    if best is None:
        raise SystemExit(f'no {kind} asset matches {words}')
    return best


def file_url(tree, keys, res, fmt):
    for k in keys:
        if k in tree:
            node = tree[k]
            for r in (res, '1k', '2k'):
                if r in node and fmt in node[r]:
                    return node[r][fmt]['url']
    return None


def main():
    credits = []
    for slot, (prefs, words, res) in SLOTS.items():
        out = os.path.join(ROOT, 'pbr', slot)
        aid, info = pick('textures', prefs, words)
        credits.append((slot, aid, info.get('name', aid)))
        if os.path.exists(os.path.join(out, 'diff.jpg')):
            print(f'{slot}: have it ({aid})')
            continue
        os.makedirs(out, exist_ok=True)
        tree = get_json(f'{API}/files/{aid}')
        diff = file_url(tree, ['Diffuse', 'diff'], res, 'jpg')
        nor = file_url(tree, ['nor_gl'], res, 'jpg')
        arm = file_url(tree, ['arm'], res, 'jpg')
        if not (diff and nor):
            raise SystemExit(f'{aid}: missing maps')
        open(os.path.join(out, 'diff.jpg'), 'wb').write(get(diff))
        open(os.path.join(out, 'nor.jpg'), 'wb').write(get(nor))
        if arm:
            open(os.path.join(out, 'arm.jpg'), 'wb').write(get(arm))
        else:  # pack AO / roughness / metal ourselves
            from PIL import Image
            ao_u = file_url(tree, ['AO'], res, 'jpg')
            ro_u = file_url(tree, ['Rough'], res, 'jpg')
            ro = Image.open(io.BytesIO(get(ro_u))).convert('L')
            ao = Image.open(io.BytesIO(get(ao_u))).convert('L').resize(ro.size) if ao_u else Image.new('L', ro.size, 255)
            Image.merge('RGB', (ao, ro, Image.new('L', ro.size, 0))).save(os.path.join(out, 'arm.jpg'), quality=92)
        print(f'{slot}: {aid} ({res})')

    prefs, words, res = HDRI
    aid, info = pick('hdris', prefs, words)
    credits.append(('sky', aid, info.get('name', aid)))
    sky = os.path.join(ROOT, 'hdri', 'sky.hdr')
    if not os.path.exists(sky):
        os.makedirs(os.path.dirname(sky), exist_ok=True)
        url = file_url(get_json(f'{API}/files/{aid}'), ['hdri'], res, 'hdr')
        open(sky, 'wb').write(get(url))
        print(f'sky: {aid} ({res})')

    prefs, words, res = DAWN
    aid, info = pick('hdris', prefs, words)
    credits.append(('sky (dawn)', aid, info.get('name', aid)))
    dawn = os.path.join(ROOT, 'hdri', 'dawn.hdr')
    if not os.path.exists(dawn):
        url = file_url(get_json(f'{API}/files/{aid}'), ['hdri'], res, 'hdr')
        open(dawn, 'wb').write(get(url))
        print(f'dawn: {aid} ({res})')

    # one sky per new place: the mountains in the morning, the desert at
    # noon, the ice under a white sky and the forest in mist (1k: the sky is
    # backdrop, the light comes from the sun)
    for name, prefs, words in [('mountain', ['kloofendal_43d_clear_puresky', 'kloofendal_48d_partly_cloudy_puresky'], ['clear']),
                               ('desert', ['qwantani_noon_puresky', 'syferfontein_1d_clear_puresky'], ['noon']),
                               ('ice', ['snow_field_puresky', 'winter_sky'], ['snow']),
                               ('forest', ['kloofendal_misty_morning_puresky', 'kloofendal_28d_misty_puresky'], ['misty'])]:
        aid, info = pick('hdris', prefs, words)
        credits.append((f'sky ({name})', aid, info.get('name', aid)))
        path = os.path.join(ROOT, 'hdri', f'{name}.hdr')
        if not os.path.exists(path):
            url = file_url(get_json(f'{API}/files/{aid}'), ['hdri'], '1k', 'hdr')
            open(path, 'wb').write(get(url))
            print(f'{name}: {aid} (1k)')

    # keep the sections other tools write (## People, ## Props)
    cred = os.path.join(ROOT, 'CREDITS.md')
    rest = ''
    if os.path.exists(cred):
        old = open(cred).read()
        cut = [old.index(h) for h in ('\n## People', '\n## Props') if h in old]
        rest = old[min(cut):] if cut else ''
    with open(cred, 'w') as f:
        f.write('# Asset credits\n\nPhoto-scanned materials and sky from [Poly Haven](https://polyhaven.com), '
                'released under CC0 (public domain). Thank you, Poly Haven.\n\n| Slot | Asset |\n|---|---|\n')
        for slot, aid, name in credits:
                f.write(f'| {slot} | [{name}](https://polyhaven.com/a/{aid}) |\n')
        f.write('\n`assets/gen/` (notebook page, leaves, cigarette paper) is generated by `tools/gen_textures.py`.\n')
        f.write(rest)


if __name__ == '__main__':
    main()
