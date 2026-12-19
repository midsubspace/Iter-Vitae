"""Generate the original journey icon as an opaque 1024px PNG (stdlib only)."""
from pathlib import Path
import math
import struct
import zlib

size = 1024
stops = [(236, 738), (401, 586), (581, 625), (786, 340)]
# Smooth cubic journey curve with milestone dots.
segments = []
for a, b, c, d in [
    (stops[0], (292, 650), (337, 583), stops[1]),
    (stops[1], (461, 577), (523, 654), stops[2]),
    (stops[2], (672, 586), (736, 440), stops[3]),
]:
    for i in range(65):
        t = i / 64
        u = 1 - t
        segments.append((u**3*a[0] + 3*u*u*t*b[0]+3*u*t*t*c[0]+t**3*d[0],
                         u**3*a[1] + 3*u*u*t*b[1]+3*u*t*t*c[1]+t**3*d[1]))
def blend(a, b, alpha):
    return tuple(round(x*(1-alpha)+y*alpha) for x, y in zip(a,b))
def clamp(x): return max(0, min(1, x))
# Render background first, then antialiased strokes in small bounding boxes.
pixels = bytearray()
for y in range(size):
    for x in range(size):
        t = clamp((x + (size-y)*0.8)/(size*1.8))
        pixels.extend(blend((12,41,52), (26,102,103), t))
def circle(x,y,r,fg):
    for yy in range(max(0,int(y-r-1)),min(size,int(y+r+2))):
        for xx in range(max(0,int(x-r-1)),min(size,int(x+r+2))):
            alpha=clamp(r+0.5-math.hypot(xx-x,yy-y))
            p=(yy*size+xx)*3
            pixels[p:p+3]=bytes(blend(pixels[p:p+3],fg,alpha))
for x,y in segments:
    circle(x,y,17,(132,225,205))
for x,y in stops[:-1]:
    circle(x,y,36,(226,250,240))
    circle(x,y,18,(33,111,111))
circle(*stops[-1],59,(250,201,115))
circle(*stops[-1],28,(16,70,77))
def chunk(tag, data):
    return struct.pack(">I",len(data))+tag+data+struct.pack(">I",zlib.crc32(tag+data)&0xffffffff)
raw = b"".join(b"\x00"+pixels[y*size*3:(y+1)*size*3] for y in range(size))
png = b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">2I5B",size,size,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(raw,9))+chunk(b"IEND",b"")
out=Path(__file__).resolve().parents[1]/"IterVitae/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
out.write_bytes(png)
print(out)
