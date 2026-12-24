# Plan of the capital (1.5 x 1.5 km). Pillow only. python3 city.py <out.jpg>
import math, random, sys
from PIL import Image, ImageDraw, ImageFont
S = 1500; L = 560; rnd = random.Random(5); img = Image.new('RGB', (S + L, S), (92, 124, 60)); dr = ImageDraw.Draw(img); C = 750
def font(z, b=True):
    try: return ImageFont.truetype('/usr/share/fonts/google-noto-vf/NotoSans[wght].ttf', z)
    except OSError: return ImageFont.load_default(z)
def pol(r, a):                                      # not a perfect circle: an old town that grew
    b = math.radians(a); r *= 1 + (.075 * math.sin(2 * b + .6) + .05 * math.sin(3 * b + 2.1) + .02 * math.sin(7 * b)) * min(1, r / 330); a = math.radians(a - 90); return C + math.cos(a) * r, C + math.sin(a) * r
for _ in range(2600):
    x, y = rnd.uniform(0, S), rnd.uniform(0, S); q = rnd.uniform(4, 9)
    if math.hypot(x - C, y - C) > math.dist(pol(660, math.degrees(math.atan2(x - C, C - y))), (C, C)): dr.ellipse([x - q, y - q, x + q, y + q], fill=rnd.choice([(48, 84, 40), (58, 96, 46), (70, 108, 52)]))
R = [0, 105, 200, 330, 470, 610]; A = [0, 38, 84, 130, 180, 222, 270, 318]       # rings and boulevards, uneven on purpose
Q = [('Stationskwartier', 338, 398, (164, 124, 92)), ('Ziekenhuiswijk', 38, 84, (176, 170, 160)), ('Industrie', 84, 130, (128, 118, 104)), ('Woonwijk Zuid', 130, 222, (158, 100, 76)), ('Regeringswijk', 222, 270, (170, 158, 128)), ('Oude stad en park', 270, 338, (150, 84, 66))]
def zone(a): return next(q for q in Q if q[1] <= a < q[2] or q[1] <= a + 360 < q[2])
road = (74, 74, 76); line = (222, 214, 190)
dr.polygon([pol(640, t) for t in range(360)], fill=(128, 126, 112)); rail = lambda x: 470 + 26 * math.sin((x - 750) / 330)
for a in A: dr.line([pol(60, a), pol(900 if a in (0, 84, 180, 270) else 640, a)], fill=road, width=22 if a in (0, 84, 180, 270) else 14)
for r in R[1:]:
    for t in range(360): dr.line([pol(r, t), pol(r, t + 1.4)], fill=road, width=16 if r != 330 else 24)
MARK = [('Centrale toren', 0, 0, 60, 60, 'tier 5'), ('Centraal station', 268, 4, 150, 46, 'eigen gebouw'), ('Ziekenhuis', 402, 66, 100, 100, 'tier 5'), ('Fabriek met schoorstenen', 540, 107, 100, 100, 'tier 5'), ('Stadion', 540, 201, 100, 100, 'tier 5'), ('Gevangenis', 540, 246, 100, 100, 'tier 5'),
        ('Rechtbank', 266, 246, 60, 60, 'tier 4'), ('Grand hotel', 153, 61, 60, 60, 'tier 5'), ('Tweelingtoren west', 153, 292, 60, 60, 'tier 5'), ('Toren zuid', 153, 155, 60, 60, 'tier 5'), ('Kathedraal', 266, 300, 60, 60, 'tier 4'), ('Woontorens', 400, 155, 100, 100, 'tier 5'), ('Theater', 266, 107, 60, 60, 'tier 5'), ('Legerbasis', 400, 246, 100, 100, 'tier 5')]
taken = [(pol(r, a), max(w, h) / 2 + 6) for _, r, a, w, h, _ in MARK]
def lot(x, y, w, h, ang, col, up):
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang)); q = [(x + c * u * w / 2 - s * v * h / 2, y + s * u * w / 2 + c * v * h / 2) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    dr.polygon([(p[0] + up * .32, p[1] + up * .32) for p in q], fill=(46, 46, 42)); dr.polygon(q, fill=col, outline=(40, 34, 30)); return q
green = [(400, 292), (400, 304), (540, 300)]
for r, a in green: x, y = pol(r, a); dr.ellipse([x - 62, y - 50, x + 62, y + 50], fill=(84, 126, 58)); [dr.ellipse([x + u - 6, y + v - 6, x + u + 6, y + v + 6], fill=(46, 84, 38)) for u, v in [(rnd.uniform(-52, 52), rnd.uniform(-38, 38)) for _ in range(26)]]
x, y = pol(400, 298); dr.ellipse([x - 26, y - 14, x + 26, y + 14], fill=(70, 134, 164))
n = 0
for i in range(1, 6):
    for r in ([R[i - 1] + (52 if i == 4 else 33), R[i] - 33] if R[i] - R[i - 1] > 100 else [(R[i] + R[i - 1]) / 2]) if i > 1 else []:
        step = math.degrees((46 if r < 330 else 40) / r); a = 0
        while a < 360:
            x, y = pol(r, a); w = rnd.uniform(28, 40); h = rnd.uniform(28, 42) if r < 470 else rnd.uniform(20, 30)
            near = min(abs((a - b + 180) % 360 - 180) for b in A) * math.pi / 180 * r
            if near > w / 2 + 15 and abs(y - rail(x)) > 38 and all(math.hypot(x - p[0], y - p[1]) > q + 20 for p, q in taken) and all(math.hypot(x - pol(*g)[0], y - pol(*g)[1]) > 74 for g in green) and rnd.random() < 1.04 - r / 2600:
                z = zone(a)[3] if r > 200 else (142, 148, 156); k = rnd.uniform(.82, 1.12); lot(x, y, w, h, a, tuple(int(min(255, v * k)) for v in z), max(6, 70 - r * .11) * rnd.uniform(.5, 1.1)); n += 1
            a += step
pts = [(x, rail(x)) for x in range(0, S + 1, 6)]
dr.line(pts, fill=(18, 18, 20), width=13); dr.line(pts, fill=(60, 60, 64), width=8); [dr.line([(x, y - 9), (x, y + 9)], fill=(24, 24, 26), width=2) for x, y in pts[::3]]
for r in (330,):                                                                                              # the quarantine wall with four gates
    for t in range(0, 360, 2):
        if min(abs((t - b + 180) % 360 - 180) for b in (0, 84, 180, 270)) > 4 and abs(pol(345, t)[1] - rail(pol(345, t)[0])) > 14: dr.line([pol(r + 15, t), pol(r + 15, t + 2)], fill=(206, 62, 46), width=6)
for b in (0, 84, 180, 270): x, y = pol(345, b); dr.rectangle([x - 15, y - 15, x + 15, y + 15], fill=(236, 190, 60), outline=(20, 20, 20), width=3)
M = [(208, 20), (208, 180), (208, 268), (470, 62), (470, 180), (470, 298)]
for r, a in M: x, y = pol(r, a); dr.ellipse([x - 13, y - 13, x + 13, y + 13], fill=(28, 96, 160), outline=(255, 255, 255), width=2); dr.text((x, y), 'M', font=font(17), fill=(255, 255, 255), anchor='mm')
for k, (name, r, a, w, h, t) in enumerate(MARK):
    x, y = pol(r, a); lot(x, y, w, h, 0 if r in (0, 268) else a, (214, 178, 92) if t == 'tier 5' else (196, 196, 200) if t == 'tier 4' else (168, 118, 84), 60 if r < 200 else 34)
    dr.ellipse([x - 15, y - 15, x + 15, y + 15], fill=(24, 24, 24), outline=(255, 255, 255), width=2); dr.text((x, y), str(k + 1), font=font(18), fill=(255, 255, 255), anchor='mm')
for name, a, b, _ in Q: x, y = pol(690, (a + b) / 2); dr.text((max(150, min(S - 150, x)), max(34, y)), name, font=font(25), fill=(255, 255, 255), anchor='mm', stroke_width=4, stroke_fill=(24, 24, 22))
dr.rectangle([S, 0, S + L, S], fill=(28, 28, 26)); X = S + 34; dr.text((X, 46), 'De Hoofdstad', font=font(42), fill=(255, 255, 255), anchor='lm'); dr.text((X, 92), 'Hoe dichter bij het midden, hoe zwaarder', font=font(23), fill=(214, 206, 184), anchor='lm')
for k, (name, *_, t) in enumerate(MARK): y = 150 + k * 44; dr.ellipse([X, y - 15, X + 30, y + 15], fill=(60, 60, 58), outline=(255, 255, 255), width=2); dr.text((X + 15, y), str(k + 1), font=font(18), fill=(255, 255, 255), anchor='mm'); dr.text((X + 46, y), name, font=font(24), fill=(245, 242, 230), anchor='lm'); dr.text((S + L - 30, y), t, font=font(20), fill=(226, 190, 100) if t == 'tier 5' else (190, 190, 186), anchor='rm')
y = 800
for col, txt in (((206, 62, 46), 'quarantainemuur om het centrum'), ((236, 190, 60), 'poort met wachtpost'), ((28, 96, 160), 'ingang van de metro'), ((60, 60, 64), 'spoor met Centraal station')): dr.rectangle([X, y - 11, X + 30, y + 11], fill=col, outline=(255, 255, 255)); dr.text((X + 46, y), txt, font=font(23), fill=(245, 242, 230), anchor='lm'); y += 42
y += 26
for a, b in (('Buitenwijken', 'tier 1 en 2, om te beginnen'), ('Binnenring', 'tier 3 en 4, met een groep'), ('Achter de muur', 'tier 4 en 5, dag en nacht gevaar'), ('Centrale toren', 'eindbaas en de beste buit')): dr.text((X, y), a, font=font(25), fill=(255, 255, 255), anchor='lm'); dr.text((X, y + 32), b, font=font(21), fill=(200, 194, 176), anchor='lm'); y += 80
dr.line([(1180, 1470), (1430, 1470)], fill=(255, 255, 255), width=6); dr.text((1305, 1446), '250 m', font=font(22), fill=(255, 255, 255), anchor='mm', stroke_width=4, stroke_fill=(24, 24, 22))
img.save(sys.argv[1], quality=90); print(n, 'plots and', len(MARK), 'landmarks')
