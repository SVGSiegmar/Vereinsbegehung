#!/usr/bin/env python3
"""Erzeugt alle App-Symbole aus den drei Vorlagen in tool/icons/ (Vereinsbegehung: Symbol V1; die D1-Vorlagen gehören zur Gartenbegehung).

Aufruf im Projektordner:  python3 tool/icons/make_icons.py
Voraussetzung: Pillow (pip install pillow)

- iOS:      symbol_d1_ios_1024.png   (Vollbild, ohne Transparenz) -> ios/.../AppIcon.appiconset
- macOS:    symbol_d1_macos_1024.png (824er Kachel mit Rand und Schatten) -> macos/.../AppIcon.appiconset
- Android:  symbol_d1_tile_1024.png  (abgerundete Kachel)  -> android/app/src/{main,halleVereine}/res/mipmap-*
- Windows:  symbol_d1_tile_1024.png  -> tool/windows/app_icon.ico (wird im Workflow verwendet)
Die Dateigroessen entsprechen den bereits vorhandenen Dateien.
"""
import glob, os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))

def master(name):
    return Image.open(os.path.join(HERE, name))

def scaled(img, size):
    if img.mode == 'RGBA':
        return img.convert('RGBa').resize((size, size), Image.LANCZOS).convert('RGBA')
    return img.resize((size, size), Image.LANCZOS)

def replace_same_size(pattern, src, rgb=False):
    n = 0
    for path in sorted(glob.glob(os.path.join(ROOT, pattern))):
        w, h = Image.open(path).size
        out = scaled(src, w)
        if rgb:
            out = out.convert('RGB')
        out.save(path, optimize=True)
        n += 1
    print(f'{pattern}: {n} Dateien')

# Vereinsbegehung: Symbol V1 (Klemmbrett mit Punktebalken und Stern)
ios, mac, tile = master('symbol_v1_ios_1024.png').convert('RGB'), master('symbol_v1_macos_1024.png').convert('RGBA'), master('symbol_v1_tile_1024.png').convert('RGBA')
replace_same_size('ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png', ios, rgb=True)
replace_same_size('macos/Runner/Assets.xcassets/AppIcon.appiconset/*.png', mac)
replace_same_size('android/app/src/main/res/mipmap-*/ic_launcher.png', tile)
replace_same_size('android/app/src/halleVereine/res/mipmap-*/ic_launcher.png', tile)

os.makedirs(os.path.join(ROOT, 'tool', 'windows'), exist_ok=True)
ico = os.path.join(ROOT, 'tool', 'windows', 'app_icon.ico')
sizes = [16, 24, 32, 48, 64, 128, 256]
big = scaled(tile, 256)
big.save(ico, format='ICO', sizes=[(s, s) for s in sizes])
print('Windows-Symbol:', ico)
