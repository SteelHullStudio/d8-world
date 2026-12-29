# From the lists in sketch.py to the land of the map greatlake: height.png and water.png (16 bit, metres x 256) and trees.png for its folder land,
# lines.json with the places in metres for the preset, and look.jpg to see what it became. Needs Pillow.
#   python3 land.py sketch.py <out folder> [size, 2048]
import ast, json, math, random, struct, sys, time
from array import array
from multiprocessing import get_context
from PIL import Image, ImageMath, ImageFilter
SRC, OUT = sys.argv[1], sys.argv[2]; N = int(sys.argv[3]) if len(sys.argv) > 3 else 2048; WORLD = 12288; SEA = 60.0; FACE = 4.0; t0 = time.time()
want = {'WATER', 'ISLES', 'LAKES', 'MOUNT', 'RAIL', 'LINK', 'ROADS', 'TOWNS', 'SHORE'}
for node in ast.parse(open(SRC).read()).body:                       # the layout has one home: the sketch
    if isinstance(node, ast.Assign) and getattr(node.targets[0], 'id', '') in want: globals()[node.targets[0].id] = ast.literal_eval(node.value)
def noise(seed, base, octs, fall=0.5):                              # the same shapes as the sketch, at any size
    rnd = random.Random(seed); tot = None; amp = 1.0; s = 0
    for o in range(octs):
        n = base * 2 ** o + 3; im = Image.frombytes('F', (n, n), struct.pack('%df' % (n * n), *[rnd.uniform(-1, 1) for _ in range(n * n)]))
        d = im.resize((N, N), Image.BICUBIC, box=(1, 1, n - 1, n - 1)); a = amp
        tot = ImageMath.lambda_eval(lambda q: q['d'] * a, d=d) if tot is None else ImageMath.lambda_eval(lambda q: q['t'] + q['d'] * a, t=tot, d=d); s += amp; amp *= fall
    k = 1.6 / s; return array('f', ImageMath.lambda_eval(lambda q: q['t'] * k, t=tot).tobytes())
def seg(px, py, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]; t = max(0, min(1, ((px - a[0]) * dx + (py - a[1]) * dy) / (dx * dx + dy * dy + 1e-12)))
    return math.hypot(px - a[0] - t * dx, py - a[1] - t * dy), t
def sm(t): t = max(0.0, min(1.0, t)); return t * t * (3 - 2 * t)
f1, f2, f3, f4, f5 = [noise(s, b, o) for s, b, o in ((3, 7, 5), (4, 7, 5), (11, 5, 4), (21, 9, 5), (33, 26, 4))]; f6 = noise(77, 160, 3)
def row(j):
    hs, ws, ds = array('f'), array('B'), array('f')
    for i in range(N):
        k = j * N + i; x, y = (i + .5) / N, (j + .5) / N; a1, a2, a3, a4, a5 = f1[k], f2[k], f3[k], f4[k], f5[k]
        calm = max(.25, min(1, (min(x, 1 - x) - .06) / .12)); wx, wy = x + (a1 * .105 + a5 * .012) * calm, y + (a2 * .105 + a4 * .016) * calm; big = 9.0; small = 9.0
        for line in WATER:
            for a, b in zip(line, line[1:]):
                if min(abs(wx - a[0]), abs(wx - b[0])) > .22 and (wx - a[0]) * (wx - b[0]) > 0: continue
                q, t = seg(wx, wy, a, b); big = min(big, q - (a[2] + t * (b[2] - a[2])))
        for lx, ly, r in LAKES:
            if abs(x - lx) < .30 and abs(y - ly) < .26: small = min(small, math.hypot((x + a1 * .050 + a5 * .006 - lx) * .8, y + a2 * .050 + a4 * .012 - ly) - r * (1 + a3 * .5))
        for lx, ly, r in ISLES:
            if abs(x - lx) < .16 and abs(y - ly) < .16: big = max(big, r - math.hypot(x + a1 * .045 + a5 * .005 - lx, y + a2 * .045 + a4 * .008 - ly))
        d = min(big, small); m = 0.0
        for a, b, r, h in MOUNT:
            q, _ = seg(x + a4 * .050 + a1 * .05, y + a3 * .035 + a5 * .016, a, b)
            if q < r: m = max(m, h * (1 - q / r) ** 1.1 * (1.12 - 1.5 * min(.45, abs(a4 + .5 * a5))))
        mt = d * WORLD
        if d < 0:
            if big < 0: deep = 22 * (1 - math.exp(big * WORLD / 120)) + a5 * 1.5
            else: deep = 8 * (1 - math.exp(small * WORLD / 45)) + a5 * .5
            hs.append(SEA - max(.4, deep) - .3); ws.append(1)
        else:
            p = (a3 + a1 * .35 + 1) * 3.4; fl = math.floor(p); fr = p - fl
            hard = sm((a4 * 1.2 + a5 * .8 + .34) / .45)                  # 0 = a long ramp, 1 = a rock face
            # never narrower than a few pixels, or it becomes a row of teeth: how much p changes over one pixel
            gx = f3[k + (i < N - 1)] - f3[k - (i > 0)] + .35 * (f1[k + (i < N - 1)] - f1[k - (i > 0)]); up, dn = k - N * (j > 0), k + N * (j < N - 1); gy = f3[dn] - f3[up] + .35 * (f1[dn] - f1[up])
            wide = min(.9, max(.34 - .315 * hard, FACE * math.hypot(gx, gy) * 1.7)); s = sm((fr - (.92 - wide)) / wide)
            land = max(0, fl + s) * 11.5 + a4 * 5 + a5 * 2.2
            near = sm(mt / (330 + 600 * max(0, a3 + .45))) ** .9                # the shore climbs to the plateaus, wide in bays
            h = SEA + .6 + min(mt, 40) * .045 + max(0, land) * near + m * 128 * sm(d / .02) + f6[k] * .35 * near
            hs.append(min(246, h)); ws.append(0)
        ds.append(m)
    return hs, ws, ds
with get_context('fork').Pool(10) as p: parts = p.map(row, range(N), 16)
H = array('f'); W = array('B'); M = array('f')
for a, b, c in parts: H.extend(a); W.extend(b); M.extend(c)
print('land drawn in %.0f s' % (time.time() - t0))
def at(x, y): return min(N - 1, max(0, int(y * N))) * N + min(N - 1, max(0, int(x * N)))
def level(x, y, r, name):                                             # level ground for a town, dry places only, eased out
    R = int(r * N); cx, cy = int(x * N), int(y * N); v = sorted(H[j * N + i] for j in range(cy - R, cy + R) for i in range(cx - R, cx + R) if 0 <= i < N and 0 <= j < N and not W[j * N + i] and math.hypot(i - cx, j - cy) < R)
    mid = max(SEA + 3, v[int(len(v) * .3)]); out = R * 1.7; far = out * 1.6
    for j in range(max(0, int(cy - far)), min(N, int(cy + far))):
        for i in range(max(0, int(cx - far)), min(N, int(cx + far))):
            k = j * N + i; q = math.hypot(i - cx, j - cy) * (1 + f4[k] * .3)
            if q < out and not W[k]: t = 1 - sm((q - R) / (out - R)); shore = sm((H[k] - SEA) / 3.0); H[k] += (mid - H[k]) * t * .92 * shore
    return mid
towns = [{'name': n, 'x': round((x - .5) * WORLD), 'z': round((.5 - y) * WORLD), 'radius': round(r * WORLD), 'ground': round(level(x, y, r * 1.15, n), 1)} for n, x, y, _, r in TOWNS]
def pt(p): return [round((p[0] - .5) * WORLD), round((.5 - p[1]) * WORLD)]
json.dump({'world': WORLD, 'water': SEA, 'towns': towns, 'rail': [{'closed': True, 'points': [pt(p) for p in RAIL]}, {'closed': False, 'points': [pt(p) for p in LINK]}], 'roads': [{'closed': c, 'width': w, 'points': [pt(p) for p in r]} for r, c, w in ROADS],
           'shore': [{'name': q[0], 'near': pt(q[1:3]), 'island': len(q) > 3} for q in SHORE]}, open(OUT + '/lines.json', 'w'), indent=1, ensure_ascii=False)
img = Image.frombytes('F', (N, N), H.tobytes()).filter(ImageFilter.Kernel((3, 3), (1, 2, 1, 2, 6, 2, 1, 2, 1))) if False else None
Image.frombytes('I;16', (N, N), array('H', (int(min(255.9, max(3, h)) * 256) for h in H)).tobytes()).save(OUT + '/height.png')
Image.frombytes('I;16', (N, N), array('H', (int(SEA * 256) if w else 0 for w in W)).tobytes()).save(OUT + '/water.png')
tree = bytearray(N * N); pix = bytearray(N * N * 3); steep = [0] * 5; snow = 168.0
for j in range(N):
    for i in range(N):
        k = j * N + i; h = H[k]; a = H[k - 1] if i else h; b = H[k - N] if j else h; g = math.hypot(h - a, h - b) * N / WORLD; edge = min(i, j, N - i, N - j) / N + f4[k] * .012 + f1[k] * .008
        v = max(0, min(1, .5 + 1.5 * (f1[k] * .55 + f4[k] * .75 + f5[k] * .45)))
        if W[k]: q = min(1, (SEA - h) / 22); c = (92 - 58 * q, 158 - 72 * q, 176 - 54 * q); sh = 0
        else:
            steep[min(4, int(g / .25))] += 1; sh = max(-.45, min(.45, ((h - a) + (h - b)) * .075)); tree[k] = 0 if g > .7 or h < SEA + 2.2 or h > snow else int(v * 255)
            c = (222, 205, 152) if h < SEA + 2.2 else (240, 243, 246) if h > snow + f5[k] * 9 else (120, 112, 100) if g > .7 else (158 - 118 * v, 172 - 98 * v, 96 - 60 * v)
            if edge < .075: c = (112, 88, 66)
            if edge < .038: c = (104, 46, 34)
        pix[3 * k:3 * k + 3] = bytes(int(max(0, min(255, q * (1 + sh)))) for q in c)
Image.frombytes('L', (N, N), bytes(tree)).save(OUT + '/trees.png'); Image.frombytes('RGB', (N, N), bytes(pix)).save(OUT + '/look.jpg', quality=90)
dry = sum(steep); wet = N * N - dry; hi = sorted(H[::97]); bed = min(H)
print('water %.1f%%, deepest %.0f m, land median %.0f m, top %.0f m, snow above %.0f m: %.1f%%' % (100 * wet / N / N, SEA - bed, hi[len(hi) // 2], max(H), snow, 100 * sum(1 for h in H if h > snow) / N / N))
print('slope of the land: ' + ', '.join('%s %.1f%%' % (n, 100 * s / dry) for n, s in zip(('to 14 degrees', '14-27', '27-37', '37-45', 'steeper'), steep))); print('towns:', ', '.join('%s %.0f m' % (t['name'] or '-', t['ground']) for t in towns)); print('%.0f s' % (time.time() - t0))
