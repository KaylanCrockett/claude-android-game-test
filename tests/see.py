"""Fails if the emulator pictures are blank or if touching the game changed nothing."""
import sys
from PIL import Image, ImageChops
d = sys.argv[1]
pics = [Image.open(f"{d}/{n}.png").convert("RGB") for n in ("1_menu", "2_garden", "3_planted")]
w, h = pics[0].size
pics = [p.crop((0, h // 12, w, h - h // 14)).resize((180, 360)) for p in pics]  # Without the system bars.
bad = 0
def check(ok, what):
    global bad
    print("ok  " if ok else "FAIL", what)
    bad += not ok
def bright(p):
    return sum(1 for r, g, b in p.getdata() if max(r, g, b) > 120) / (180 * 360)
def changed(a, b):
    return sum(1 for v in ImageChops.difference(a, b).convert("L").getdata() if v > 25) / (180 * 360)
check(bright(pics[0]) > 0.03, f"the menu is drawn ({bright(pics[0]):.3f})")
check(changed(pics[0], pics[1]) > 0.05, f"tapping start opens the garden ({changed(pics[0], pics[1]):.3f})")
check(changed(pics[1], pics[2]) > 0.004, f"dragging a seed plants it ({changed(pics[1], pics[2]):.4f})")
sys.exit(bad > 0)
