"""Generate opaque sRGB app icons with a folded wave motif."""
import json, math, struct, zlib
from pathlib import Path

assets = Path('App/Assets.xcassets')
assets.mkdir(exist_ok=True)
info = dict(version=1,author="xcode")
(assets/'Contents.json').write_text(json.dumps(dict(info=info)))

def chunk(tag, data):
    return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))

def icon(name, base, light):
    folder = assets/(name+'.appiconset')
    folder.mkdir(exist_ok=True)
    pixels = bytearray()
    for j in range(1024):
        pixels.append(0)
        y = j/1024
        for i in range(1024):
            x = i/1024
            a = .12+.6*x*(1-y)+.22*y
            curve = .5+.115*math.sin(7*x-3.5)
            d = min(math.hypot(max(0,abs(x-.5)-.27),y-curve-offset) for offset in (-.136,0,.136))
            b = min(1,max(0,(.046-d)*650))
            for c,h in zip(base,light):
                pixels.append(round((c*(1-a)+h*a)*(1-b)+b*249))
    data = b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',1024,1024,8,2,0,0,0))
    data += chunk(b'sRGB',bytes([0]))+chunk(b'IDAT',zlib.compress(pixels))+chunk(b'IEND',b'')
    (folder/'Icon.png').write_bytes(data)
    image = dict(filename='Icon.png',idiom='universal',platform='ios',size='1024x1024')
    (folder/'Contents.json').write_text(json.dumps(dict(images=[image],info=info)))

icon('AppIcon',(0,16,70),(0,234,202))
icon('Ember',(76,0,35),(255,145,38))
icon('Violet',(41,8,81),(223,90,255))
