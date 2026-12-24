"""Downloads the CC0 photo-scanned props Paper Sea places in its scenes, from
Poly Haven (https://polyhaven.com, all assets CC0), as glTF with 1k textures.

    python3 -I godot/tools/fetch_models.py

Downloads into godot/tools/.ph_cache/<id>/ (not committed), then slims each
scan for phones with gltfpack (npm package; set GLTFPACK to its path or have
npx) to a triangle budget, writing godot/assets/props/<id>.glb with the 1k
textures embedded, and lists them in godot/assets/CREDITS.md."""
import json
import sys, os, shutil, subprocess, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', 'assets')
CACHE = os.path.join(HERE, '.ph_cache')
API = 'https://api.polyhaven.com'
UA = {'User-Agent': 'PaperSea-asset-fetch/1.0'}

# triangle budgets for phones (the normal maps keep the scanned detail)
BUDGET = {'coast_rocks_01': 14000, 'coast_rocks_02': 14000, 'coast_land_rocks_03': 14000,
          'coastal_cliff_01': 22000, 'ship_pinnace': 26000, 'modular_wooden_pier': 14000,
          'rock_moss_set_01': 9000,
          # many copies on every boat: keep them light
          'mountainside': 16000, 'rock_face_01': 6000, 'rock_face_02': 6000, 'boulder_01': 2500,
          'namaqualand_boulder_02': 2500, 'namaqualand_cliff_02': 9000, 'quiver_tree_01': 7000,
          'dead_tree_trunk': 3000, 'tree_stump_01': 1500, 'fern_02': 2500, 'rock_moss_set_02': 8000,
          'shrub_02': 3000, 'modular_street_seating': 2500, 'coastal_cliff_04': 16000,
          'old_tyre': 1500, 'plastic_crate_01': 1800, 'lifebuoy': 1500, 'plastic_jerrycan': 1500}
# these keep 1k textures; the rest are cut to 512
BIG = {'coastal_cliff_01', 'coast_rocks_01', 'coast_rocks_02', 'coast_land_rocks_03', 'mountainside', 'coastal_cliff_04'}
# id: texture resolution. 1k keeps the APK light; the cliff gets 2k.
MODELS = {
    'ship_pinnace': '1k', 'lifebuoy': '1k', 'ocean_buoy': '1k', 'lateral_sea_marker': '1k',
    'wooden_crate_01': '1k', 'Barrel_01': '1k', 'wooden_barrels_01': '1k', 'Lantern_01': '1k',
    'street_lamp_01': '1k', 'fire_hydrant': '1k', 'water_manhole_cover': '1k', 'can_rusted': '1k',
    'old_tyre': '1k', 'plastic_crate_01': '1k', 'plastic_jerrycan': '1k', 'trashbag': '1k', 'metal_trash_can': '1k',
    'coast_rocks_01': '1k', 'coast_rocks_02': '1k', 'coast_land_rocks_03': '1k', 'coastal_cliff_01': '1k',
    'rock_moss_set_01': '1k', 'rubber_duck_toy': '1k', 'cardboard_box_01': '1k',
    # mountains, desert, ice and forest
    'mountainside': '1k', 'rock_face_01': '1k', 'rock_face_02': '1k', 'boulder_01': '1k',
    'namaqualand_boulder_02': '1k', 'namaqualand_cliff_02': '1k', 'quiver_tree_01': '1k',
    'dead_tree_trunk': '1k', 'tree_stump_01': '1k', 'fern_02': '1k', 'rock_moss_set_02': '1k',
    'shrub_02': '1k', 'modular_street_seating': '1k', 'coastal_cliff_04': '1k',
    
}


def get(url):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=180) as r:
        return r.read()


def tris(gltf):
    g = json.load(open(gltf))
    return sum(g['accessors'][p['indices']]['count'] // 3 for m in g['meshes'] for p in m['primitives'])


def pack(mid, src):
    dst = os.path.join(ROOT, 'props', mid + '.glb')
    if os.path.exists(dst):
        return
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if mid not in BIG:
        # small props: 512 px textures are plenty on a phone screen
        from PIL import Image
        tmp = src + '.small'
        shutil.rmtree(tmp, ignore_errors=True)
        shutil.copytree(src, tmp)
        for root, _, files in os.walk(tmp):
            for f in files:
                if f.endswith(('.jpg', '.png')):
                    im = Image.open(os.path.join(root, f))
                    if max(im.size) > 512:
                        im.resize((512, 512 * im.size[1] // im.size[0]), Image.LANCZOS).save(os.path.join(root, f), quality=88)
        src = tmp
    gltf = os.path.join(src, mid + '.gltf')
    ratio = min(1.0, BUDGET.get(mid, 5000) / max(tris(gltf), 1))
    tool = [os.environ['GLTFPACK']] if os.environ.get('GLTFPACK') else ['npx', '--yes', 'gltfpack']
    cmd = tool + ['-i', gltf, '-o', dst, '-noq']
    if ratio < 1.0:
        cmd += ['-si', f'{ratio:.4f}', '-sa']
    subprocess.run(cmd, check=True)
    print(f'{mid}: packed, {ratio:.3f} of {tris(gltf)} triangles')


def main():
    cat = json.loads(get(f'{API}/assets?t=models'))
    done = []
    only = set(sys.argv[1:])
    for mid, res in MODELS.items():
        if only and mid not in only:
            done.append((mid, cat.get(mid, {}).get('name', mid)))
            continue
        if mid not in cat:
            print(f'{mid}: not in the catalogue, skipped')
            continue
        out = os.path.join(CACHE, mid)
        done.append((mid, cat[mid].get('name', mid)))
        if os.path.exists(os.path.join(out, mid + '.gltf')):
            pack(mid, out)
            continue
        tree = json.loads(get(f'{API}/files/{mid}'))
        node = tree['gltf'].get(res) or tree['gltf']['1k']
        g = node['gltf']
        os.makedirs(out, exist_ok=True)
        for rel, inc in g.get('include', {}).items():
            p = os.path.normpath(os.path.join(out, rel))
            assert p.startswith(os.path.normpath(out))
            os.makedirs(os.path.dirname(p), exist_ok=True)
            open(p, 'wb').write(get(inc['url']))
        open(os.path.join(out, mid + '.gltf'), 'wb').write(get(g['url']))
        print(f'{mid}: ok')
        pack(mid, out)
    cred = os.path.join(ROOT, 'CREDITS.md')
    text = open(cred).read() if os.path.exists(cred) else ''
    marker = '\n## Props\n'
    text = text.split(marker)[0].rstrip() + '\n' + marker + '\nPhoto-scanned models from [Poly Haven](https://polyhaven.com), CC0, fetched by `tools/fetch_models.py`:\n\n'
    text += '\n'.join(f'- [{n}](https://polyhaven.com/a/{m})' for m, n in done) + '\n'
    text += ('\n`assets/pbr/hullpaint/` (the weathered paint on the fishing boats) is made from '
             '[Blue Metal Plate](https://polyhaven.com/a/blue_metal_plate), CC0, turned to greyscale '
             'so each boat keeps its own colour.\n')
    open(cred, 'w').write(text)


if __name__ == '__main__':
    main()
