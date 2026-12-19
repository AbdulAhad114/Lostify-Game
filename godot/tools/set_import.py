"""Sets mobile-friendly import options for every texture under assets/:
GPU (ETC2/ASTC) compression and mipmaps, normal-map mode for normal maps,
lossless + mipmaps for HDR skies. Run before `godot --import`."""
import os, re, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets')
EXT = ('.png', '.jpg', '.jpeg', '.hdr', '.exr')


def wanted(path):
    name = os.path.basename(path).lower()
    hdr = name.endswith(('.hdr', '.exr'))
    normal = name.startswith('nor') or 'normal' in name
    return {
        'compress/mode': '0' if hdr else '2',
        'compress/normal_map': '1' if normal else '0',
        'mipmaps/generate': 'true',
        'detect_3d/compress_to': '0',
    }


changed = 0
for dirpath, _, files in os.walk(ROOT):
    for f in files:
        if not f.lower().endswith(EXT):
            continue
        src = os.path.join(dirpath, f)
        imp = src + '.import'
        params = wanted(src)
        if os.path.exists(imp):
            text = open(imp).read()
        else:
            text = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
        new = text
        for k, v in params.items():
            line = f'{k}={v}'
            if re.search(rf'^{re.escape(k)}=', new, re.M):
                new = re.sub(rf'^{re.escape(k)}=.*$', line, new, flags=re.M)
            else:
                new = new.rstrip('\n') + '\n' + line + '\n'
        if new != text:
            open(imp, 'w').write(new)
            changed += 1
print(f'import settings updated for {changed} texture(s)')
