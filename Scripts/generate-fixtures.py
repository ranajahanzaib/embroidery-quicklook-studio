"""Generate original geometric fixtures using pyembroidery 1.5.1."""
from pathlib import Path
from pyembroidery import EmbPattern, STITCH, COLOR_CHANGE, JUMP, END, write, read
root = Path(__file__).resolve().parents[1] / "Fixtures"
for ext in ("dst", "pes", "jef"):
    p = EmbPattern()
    p.add_thread("#57c995")
    p.add_thread("#f5bb64")
    for x, y in [(0,0),(100,0),(100,100),(0,100),(0,0)]:
        p.add_stitch_absolute(STITCH,x,y)
    p.add_stitch_absolute(COLOR_CHANGE,0,0)
    p.add_stitch_absolute(JUMP,20,20)
    p.add_stitch_absolute(STITCH,80,80)
    p.add_stitch_absolute(END,80,80)
    path = root / ext.upper() / ("square." + ext)
    write(p,str(path))
    q = read(str(path))
    print(ext, q.bounds(), len(q.stitches), q.count_stitch_commands(STITCH), q.count_stitch_commands(JUMP), q.count_stitch_commands(COLOR_CHANGE))
