"""Generate an original floral stitch-path fixture using pyembroidery 1.5.1."""
from pathlib import Path
from math import sin, cos, pi
from pyembroidery import EmbPattern, STITCH, JUMP, COLOR_CHANGE, END, write

p = EmbPattern()
for color in ("#68c7aa", "#e8ab65", "#d47ca5"):
    p.add_thread(color)

def path(points):
    for i, (x, y) in enumerate(points):
        p.add_stitch_absolute(JUMP if i == 0 else STITCH, round(x*10), round(y*10))

# Stem and leaves in millimeters.
path([(5*sin(t*pi/40), 45-t*1.5) for t in range(41)])
for cy, side in [(25,-1),(10,1)]:
    for offset in range(3):
        path([(side*(17*sin(t*pi/40)+offset), cy-12*sin(t*pi/40)+t*.08) for t in range(41)])
p.add_stitch_absolute(COLOR_CHANGE,0,0)
for r in (3,4,5,6):
    path([(r*cos(t*2*pi/64),-18+r*sin(t*2*pi/64)) for t in range(65)])
p.add_stitch_absolute(COLOR_CHANGE,0,0)
for k in range(6):
    a = k*2*pi/6
    for layer in range(3):
        path([((7+(20-layer*2)*sin(t*pi/60))*cos(a)+
               (5-layer)*sin(t*2*pi/60)*sin(a),
               -18+(7+(20-layer*2)*sin(t*pi/60))*sin(a)-
               (5-layer)*sin(t*2*pi/60)*cos(a)) for t in range(61)])
p.add_stitch_absolute(END,0,0)
write(p,str(Path(__file__).resolve().parents[1]/"Fixtures/PES/flora.pes"))
