# The layout of the map greatlake (12 x 12 km): water, mountains, towns, roads and railway as lists of points, drawn as a picture to look at.
# Needs Pillow. python3 sketch.py <out.jpg>. land.py makes the real land out of the same lists.
import math, random, sys, struct
from multiprocessing import get_context
from PIL import Image, ImageDraw, ImageFont, ImageFilter
N = 1000; KM = 12.0; OUT = sys.argv[1]
def noise(seed, base, octs, fall=0.5):
    rnd = random.Random(seed); tot = [0.0] * (N * N); amp = 1.0; s = 0
    for o in range(octs):
        n = base * 2 ** o + 3
        im = Image.frombytes('F', (n, n), struct.pack('%df' % (n * n), *[rnd.uniform(-1, 1) for _ in range(n * n)]))
        d = im.resize((N, N), Image.BICUBIC, box=(1, 1, n - 1, n - 1)).tobytes(); v = struct.unpack('%df' % (N * N), d)
        tot = [a + amp * b for a, b in zip(tot, v)]; s += amp; amp *= fall
    return [a / s * 1.6 for a in tot]
# the great water: x, y, half width (all 0..1)
WATER = [[(-.02,.31,.011),(.07,.29,.012),(.15,.34,.013),(.22,.36,.018),(.29,.43,.035),(.37,.45,.062),(.46,.47,.075),(.54,.44,.055),(.60,.37,.036),(.655,.30,.034),(.68,.235,.016)],
         [(.54,.44,.055),(.585,.54,.058),(.66,.605,.040),(.74,.625,.022),(.80,.69,.014),(.90,.70,.012),(1.02,.76,.011)],
         [(.40,.46,.05),(.385,.57,.034),(.35,.655,.016)], [(.655,.30,.02),(.70,.335,.014)]]
ISLES = [(.475,.485,.021),(.40,.435,.013),(.575,.505,.012),(.44,.515,.007)]
LAKES = [(.21,.22,.013),(.36,.235,.016),(.55,.155,.014),(.83,.15,.016),(.875,.36,.017),(.895,.53,.012),(.16,.47,.018),(.135,.62,.012),(.285,.665,.017),(.30,.88,.015),(.45,.84,.021),(.585,.88,.012),(.63,.715,.014),(.83,.82,.022),(.72,.50,.011),(.475,.31,.010)]
MOUNT = [((.24,.15),(.45,.13),.085,1.1),((.80,.20),(.88,.29),.066,1.05),((.13,.72),(.235,.83),.080,1.1),((.70,.845),(.735,.86),.05,.5),((.30,.56),(.31,.57),.035,.3)]
def seg(px, py, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]; t = max(0, min(1, ((px - a[0]) * dx + (py - a[1]) * dy) / (dx * dx + dy * dy + 1e-12)))
    return math.hypot(px - a[0] - t * dx, py - a[1] - t * dy), t
f1, f2, f3, f4, f5 = [noise(s, b, o) for s, b, o in ((3, 7, 5), (4, 7, 5), (11, 5, 4), (21, 9, 5), (33, 26, 4))]
def row(j):
    out = []
    for i in range(N):
        k = j * N + i; x, y = i / N, j / N; calm = max(.25, min(1, (min(x, 1 - x) - .06) / .12)); wx, wy = x + (f1[k] * .105 + f5[k] * .012) * calm, y + (f2[k] * .105 + f4[k] * .016) * calm; d = 9.0
        for line in WATER:
            for a, b in zip(line, line[1:]):
                q, t = seg(wx, wy, a, b); d = min(d, q - (a[2] + t * (b[2] - a[2])))
        for lx, ly, r in LAKES: d = min(d, math.hypot((x + f1[k] * .050 + f5[k] * .006 - lx) * .8, y + f2[k] * .050 + f4[k] * .012 - ly) - r * (1 + f3[k] * .5))
        for lx, ly, r in ISLES: d = max(d, r - math.hypot(x + f1[k] * .045 + f5[k] * .005 - lx, y + f2[k] * .045 + f4[k] * .008 - ly))
        m = 0.0
        for a, b, r, h in MOUNT:
            q, _ = seg(x + f4[k] * .050 + f1[k] * .05, y + f3[k] * .035 + f5[k] * .016, a, b)
            if q < r: m = max(m, h * (1 - q / r) ** 1.1 * (1.12 - 1.5 * min(.45, abs(f4[k] + .5 * f5[k]))))
        p = (f3[k] + f1[k] * .35 + 1) * 3.4; fl = math.floor(p); fr = p - fl; s = max(0, min(1, (fr - .80) / .12)); s = s * s * (3 - 2 * s); cliff = 1 - abs(2 * s - 1) if 0 < s < 1 else 0
        land = (fl + s) * .075 + f4[k] * .035 + f5[k] * .010; near = max(0, min(1, d / .035))
        h = land * near + m * max(0, min(1, d / .02))
        edge = min(x, y, 1 - x, 1 - y) + f4[k] * .012 + f1[k] * .008
        out.append((d, h, m, edge, cliff * near))
    return out
with get_context("fork").Pool(8) as p: rows = p.map(row, range(N), 25)
def lerp(a, b, t): return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))
img = Image.new('RGB', (N, N)); px = img.load()
for j in range(N):
    for i in range(N):
        d, h, m, e, cl = rows[j][i]; k = j * N + i
        a, b = rows[j][max(0, i - 1)][1], rows[max(0, j - 1)][i][1]; sh = max(-.42, min(.42, ((h - a) + (h - b)) * 9))
        if d < 0:
            c = lerp((92, 158, 176), (38, 98, 128), min(1, -d / .035)); sh = 0
            if e < .04: c = lerp(c, (120, 150, 60), .55)
        else:
            v = max(0, min(1, .5 + 1.5 * (f1[k] * .55 + f4[k] * .75 + f5[k] * .45)))   # 0 = open grass, 1 = dense forest
            c = lerp(lerp((158, 172, 96), (98, 134, 64), min(1, v * 2)), (40, 74, 36), max(0, v * 2 - 1)); c = lerp(c, tuple(min(255, q * 1.18) for q in c), max(0, min(1, h * 1.6)))
            if cl > .15 and m < .3: c = lerp(c, (112, 104, 84), min(.8, cl))
            if m > .34: c = lerp(c, (118, 112, 100), min(1, (m - .34) / .16))
            if m > .66 + f5[k] * .05: c = (240, 243, 246)
            beach = max(.0012, .003 + .012 * (f3[k] + f5[k] * .5))
            if d < beach and m < .25: c = (222, 205, 152)
            if e < .075: c = lerp(c, (112, 88, 66), .88)
            if e < .038: c = lerp((122, 52, 38), (92, 40, 32), .5 + .5 * f5[k])
        px[i, j] = tuple(int(max(0, min(255, v * (1 + sh)))) for v in c)
S = 2; img = img.resize((N * S, N * S), Image.LANCZOS); dr = ImageDraw.Draw(img); W = N * S
def spline(p, closed=False, n=40):
    q = [p[-1]] + p + p[:2] if closed else [p[0]] + p + [p[-1]]; o = []
    for a, b, c, d in zip(q, q[1:], q[2:], q[3:]):
        for u in range(n):
            t = u / n; o.append(tuple(.5 * (2 * b[z] + (c[z] - a[z]) * t + (2 * a[z] - 5 * b[z] + 4 * c[z] - d[z]) * t * t + (3 * b[z] - a[z] - 3 * c[z] + d[z]) * t ** 3) for z in (0, 1)))
    return o + ([o[0]] if closed else [p[-1]])
def at(p): return rows[max(0, min(N - 1, int(p[1] * N)))][max(0, min(N - 1, int(p[0] * N)))]
def P(p): return (p[0] * W, p[1] * W)
def way(line, width, col, edge, rail=False):
    for a, b in zip(line, line[1:]): dr.line([P(a), P(b)], fill=edge, width=width + 4)
    for a, b in zip(line, line[1:]): dr.line([P(a), P(b)], fill=col, width=width)
    wet = 0
    for i, (a, b) in enumerate(zip(line, line[1:])):
        d, h, m, e, _ = at(a); ang = math.atan2(b[1] - a[1], b[0] - a[0]); n = (-math.sin(ang), math.cos(ang))
        if d < .001:
            wet += 1
            for s in (-1, 1): o = s * (width / 2 + 4); dr.line([(a[0] * W + n[0] * o, a[1] * W + n[1] * o), (b[0] * W + n[0] * o, b[1] * W + n[1] * o)], fill=(250, 250, 250), width=3)
        if rail and m > .30: dr.line([P(a), P(b)], fill=(60, 60, 60) if i % 4 < 2 else (215, 215, 215), width=width + 5)
        elif rail and i % 3 == 0: o = width / 2 + 4; dr.line([(a[0] * W - n[0] * o, a[1] * W - n[1] * o), (a[0] * W + n[0] * o, a[1] * W + n[1] * o)], fill=edge, width=2)
RAIL = [(.215,.50),(.225,.56),(.215,.665),(.265,.745),(.36,.765),(.49,.725),(.60,.775),(.71,.765),(.79,.715),(.822,.60),(.805,.46),(.79,.35),(.745,.245),(.63,.185),(.52,.235),(.40,.25),(.285,.24),(.215,.30),(.20,.40)]
LINK = [(.555,.215),(.545,.275),(.503,.345),(.489,.42),(.489,.49),(.489,.57),(.505,.66),(.525,.715),(.565,.755)]
ROADS = [([(.20,.51),(.18,.40),(.19,.29),(.28,.215),(.40,.235),(.52,.255),(.64,.165),(.76,.255),(.772,.33),(.825,.47),(.835,.61),(.80,.725),(.71,.785),(.60,.80),(.49,.75),(.36,.79),(.255,.72),(.235,.60)], True, 9),
         ([(.52,.255),(.505,.34),(.475,.42),(.475,.49),(.475,.57),(.49,.66),(.49,.75)], False, 9),
         ([(.49,.62),(.42,.665),(.37,.615),(.29,.585),(.20,.51)], False, 6), ([(.825,.47),(.775,.465),(.757,.50),(.715,.525),(.74,.62),(.80,.725)], False, 6), ([(.52,.27),(.43,.33),(.405,.385),(.445,.40),(.478,.40)], False, 4),
         ([(.49,.75),(.51,.83),(.62,.86),(.71,.785)], False, 5), ([(.36,.79),(.375,.85),(.255,.865),(.225,.80),(.255,.72)], False, 5), ([(.835,.61),(.875,.62),(.86,.72),(.875,.755),(.84,.765),(.80,.725)], False, 4),
         ([(.20,.51),(.12,.53),(.10,.45),(.12,.38),(.18,.40)], False, 4), ([(.64,.165),(.68,.12),(.7507,.1394),(.775,.19),(.76,.255)], False, 4), ([(.19,.29),(.15,.23),(.15,.18)], False, 4)]
TOWNS = [('Hoofdstad', .49, .735, 110, .054), ('Havenstad', .52, .27, 34, .026), ('Weststad', .205, .52, 34, .026), ('Ooststad', .815, .47, 30, .025), ('Spoordorp', .355, .775, 16, .016), ('Rivierdorp', .785, .745, 16, .016), ('Bergdorp', .755, .245, 13, .014), ('Meerdorp', .30, .228, 14, .015),
         ('', .64, .165, 9, .011), ('', .715, .52, 9, .012), ('', .60, .795, 9, .012), ('', .385, .635, 8, .011), ('', .235, .635, 8, .010), ('', .255, .865, 7, .010), ('', .86, .72, 7, .010), ('', .12, .53, 6, .009), ('', .15, .18, 6, .009), ('', .7507, .1394, 6, .009), ('', .84, .61, 8, .011)]
# places at the water: name, about where (snapped to the shore), 'isle' = no road
SHORE = [('harbour with a quay and sheds', .545, .335), ('marina', .285, .525), ('seaside town with a promenade', .652, .552), ('lighthouse', .607, .385), ('fishing village', .275, .425), ('campsite at the lake', .255, .625), ('swimming lake', .815, .14), ('waterworks', .705, .725), ('ferry house and landing', .53, .565), ("smugglers' island", .598, .541, 1),
         ('hotel at the lake', .692, .475), ('boathouses', .385, .345), ('fishing spot with jetties', .815, .775), ('water mill', .145, .31), ('stranded freighter', .60, .615), ('army post at the river', .905, .672), ('hut at the mountain lake', .178, .212), ('tackle shop', .172, .50), ('shipyard', .335, .515), ('log cabins with a jetty', .43, .43)]
def shore(x, y):
    return min(((i / N, j / N) for j in range(int((y - .05) * N), int((y + .05) * N)) for i in range(int((x - .05) * N), int((x + .05) * N)) if .004 < rows[j][i][0] < .009 and rows[j][i][2] < .3), key=lambda q: math.hypot(q[0] - x, q[1] - y))
import heapq
def path(a, goals):                                  # the cheapest dry way to the nearest road, on a grid of 60 m
    n = 200; g = {(int(q[0] * n), int(q[1] * n)): q for q in goals}; s = (int(a[0] * n), int(a[1] * n)); best = {s: 0}; came = {}; heap = [(0, s)]
    while heap:
        c, u = heapq.heappop(heap)
        if u in g:
            o = [g[u]]
            while u in came: u = came[u]; o.append(((u[0] + .5) / n, (u[1] + .5) / n))
            return (o[:-1] if len(o) > 1 else o)[::-1] and [a] + (o[:-1] if len(o) > 1 else o)[::-1]
        if c > best[u]: continue
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            v = (u[0] + dx, u[1] + dy); q = at(((v[0] + .5) / n, (v[1] + .5) / n))
            if q[0] < .002 or not 0 < v[0] < n or not 0 < v[1] < n: continue
            w = c + math.hypot(dx, dy) * (1 + 14 * q[2] + 3 * q[4])
            if w < best.get(v, 1e9): best[v] = w; came[v] = u; heapq.heappush(heap, (w, v))
    return None
PLACES = [(q[0],) + shore(q[1], q[2]) + (len(q) > 3,) for q in SHORE]; net = [p for r, cl, w in ROADS for p in spline(r, cl) if at(p)[0] > .002]
for name, x, y, isle in PLACES:
    q = None if isle else path((x, y), net)
    if q: way(spline(q[:1] + q[2:-1:3] + q[-1:], False, 12), 3, (206, 192, 156), (92, 84, 66))
    elif not isle: print('no road to', name)
rnd = random.Random(8)
for r, cl, w in ROADS[::-1]: way(spline(r, cl), w, (236, 226, 196) if w > 5 else (206, 192, 156), (92, 84, 66))
for name, x, y, n, r in TOWNS:                       # streets from a middle outwards, with a ring: no chessboard
    st = 4 + n // 12; base = rnd.random()
    for s in range(st):
        ang = (s + base) * 2 * math.pi / st + rnd.uniform(-.2, .2); p = (x, y); line = [p]
        for q in range(7): ang += rnd.uniform(-.22, .22); p = (p[0] + math.cos(ang) * r / 6, p[1] + math.sin(ang) * r / 6); line.append(p)
        for a, b in zip(line, line[1:]):
            if at(b)[0] < .004 or at(b)[2] > .25: break
            dr.line([P(a), P(b)], fill=(214, 204, 178), width=3)
            for side in (-1, 1):
                for u in (.25, .75):
                    if rnd.random() < .86 - .35 * math.hypot(b[0] - x, b[1] - y) / r:
                        o = side * rnd.uniform(6.5, 9); g = rnd.uniform(2.6, 4.6) * (1.25 if n > 30 else 1); cx = (a[0] + (b[0] - a[0]) * u) * W - math.sin(ang) * o; cy = (a[1] + (b[1] - a[1]) * u) * W + math.cos(ang) * o
                        if at((cx / W, cy / W))[0] < .003: continue
                        c, s2 = math.cos(ang), math.sin(ang); dr.polygon([(cx + c * X * g - s2 * Y * g, cy + s2 * X * g + c * Y * g) for X, Y in ((-1.2, -.8), (1.2, -.8), (1.2, .8), (-1.2, .8))], fill=rnd.choice([(118, 58, 46), (134, 72, 54), (96, 74, 66), (146, 98, 74)]), outline=(52, 34, 30))
    for rr in ([.45] if n < 30 else [.35, .72]):
        ring = [(x + math.cos(t * math.pi / 18) * r * rr * (1 + .12 * math.sin(t + n)), y + math.sin(t * math.pi / 18) * r * rr * (1 + .1 * math.cos(t * .7 + n))) for t in range(37)]
        for a, b in zip(ring, ring[1:]):
            if at(a)[0] > .004: dr.line([P(a), P(b)], fill=(214, 204, 178), width=3)
rail = spline(RAIL, True); link = spline(LINK); way(rail, 5, (40, 40, 44), (18, 18, 20), True); way(link, 5, (40, 40, 44), (18, 18, 20), True)
def font(z):
    for f in ('/usr/share/fonts/dejavu-sans-fonts/DejaVuSans-Bold.ttf', '/usr/share/fonts/google-noto-vf/NotoSans[wght].ttf', 'DejaVuSans-Bold.ttf'):
        try: return ImageFont.truetype(f, z)
        except OSError: pass
    return ImageFont.load_default(z)
def label(t, x, y, z=26, c=(255, 255, 255)): dr.text(P((x, y)), t, font=font(z), fill=c, anchor='mm', stroke_width=4, stroke_fill=(24, 24, 22))
for name, x, y, n, r in TOWNS:
    if name: label(name, x, y - r - .012, 28 if n > 30 else 23); q = min(rail, key=lambda p: math.hypot(p[0] - x, p[1] - y)); dr.rectangle([q[0] * W - 9, q[1] * W - 9, q[0] * W + 9, q[1] * W + 9], fill=(214, 48, 38), outline=(255, 255, 255), width=3)
label('deadly rim: the dead come from here', .5, .017, 25, (255, 190, 170)); label('wasteland', .5, .057, 25, (240, 214, 180))
label('snow only on the tops', .35, .085, 22); label('the great water', .43, .475, 27, (214, 238, 248)); label('less deadly further in', .085, .265, 20, (214, 240, 170)); label('less deadly further in', .92, .642, 20, (214, 240, 170))
lx, ly = .075, .905; dr.rectangle([P((lx - .012, ly - .018)), P((lx + .29, ly + .062))], fill=(28, 28, 26), outline=(230, 224, 200), width=2)
for n, (col, txt) in enumerate([((40, 74, 36), 'dense wood'), ((98, 134, 64), 'open wood'), ((158, 172, 96), 'open grass'), ((222, 205, 152), 'beach'), ((112, 104, 84), 'rock face'), ((38, 98, 128), 'deep water')]):
    a, b = lx + (n // 3) * .145, ly + (n % 3) * .022; dr.rectangle([P((a, b - .006)), P((a + .018, b + .006))], fill=col, outline=(255, 255, 255)); dr.text(P((a + .024, b)), txt, font=font(20), fill=(245, 242, 230), anchor='lm')
dr.line([P((.80, .965)), P((.80 + 2 / KM, .965))], fill=(255, 255, 255), width=6); label('2 km', .80 + 1 / KM, .95, 22)
for n, (name, x, y, isle) in enumerate(PLACES):
    a, b = P((x, y)); dr.ellipse([a - 17, b - 17, a + 17, b + 17], fill=(20, 92, 150), outline=(255, 255, 255), width=3); dr.text((a, b), str(n + 1), font=font(19), fill=(255, 255, 255), anchor='mm')
full = Image.new('RGB', (W, W + 250), (28, 28, 26)); full.paste(img, (0, 0)); img = full; dr = ImageDraw.Draw(img); dr.text((60, W + 32), 'Places at the water', font=font(27), fill=(255, 255, 255), anchor='lm')
for n, q in enumerate(PLACES):
    a, b = 76 + (n // 5) * 485, W + 78 + (n % 5) * 35; dr.ellipse([a - 15, b - 15, a + 15, b + 15], fill=(20, 92, 150), outline=(255, 255, 255), width=2); dr.text((a, b), str(n + 1), font=font(17), fill=(255, 255, 255), anchor='mm'); dr.text((a + 26, b), q[0], font=font(21), fill=(245, 242, 230), anchor='lm')
img.save(OUT, quality=90); print('water %.0f%%' % (100 * sum(1 for r in rows for q in r if q[0] < 0) / N / N))
