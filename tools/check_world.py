"""Reads a finished world and tells what stands where: buildings twice, buildings out of place, places at the water.

    python3 tools/check_world.py <game folder> [<world folder>] [--plots] [--names <part of a name>]

Without a world it only counts how many buildings of the game fit each kind of plot (--plots shows that for a world too).
With --land <the folder land of d8-world> it also looks at the drawing: lone buildings that do not belong where they stand, and the places at the water.
Extra buildings of a server are read when their folder is given with --more <folder>.
"""
import glob, json, os, re, sys
import xml.etree.ElementTree as ET
from collections import Counter, defaultdict

SKIP = re.compile(r'filler|rubble|crater_|lot_vacant|^part_|_part_|^rwg_tile|^sign_|^street_|^bridge_|^road_|^parking_lot|^deco_|^d8_road')
UNUSED = {'navonly', 'devonly', 'testonly', 'biomeonly'}


class Poi:
    def __init__(self, path):
        self.name = os.path.basename(path)[:-4].lower(); p = {}
        for e in ET.parse(path).getroot().findall('property'):
            if e.get('name'): p[e.get('name').lower()] = e.get('value') or ''
        words = lambda k: {w.strip().lower() for w in p.get(k, '').split(',') if w.strip()}
        self.tags, self.themes, self.zoning = words('tags'), words('themetags'), words('zoning')
        size = [int(float(v)) for v in p.get('prefabsize', '0,0,0').split(',')]; self.size = size if len(size) == 3 else [0, 0, 0]
        self.tier = int(p.get('difficultytier', '0') or 0); self.facing = int(p.get('rotationtofacenorth', '0') or 0); self.offset = int(float(p.get('yoffset', '0') or 0))
        self.props = p; self.part = bool(self.tags & {'streettile', 'part'})
        self.usable = bool(self.tags) and not self.tags & UNUSED
        self.counts = not self.part and not SKIP.search(self.name)

    def fits(self, w, d, least=None):
        x, z = self.size[0], self.size[2]; a, b = least or (w, d)
        return a <= x <= w and b <= z <= d or a <= z <= w and b <= x <= d


def pois(folders):
    all_ = {}
    for folder in folders:
        for path in glob.glob(os.path.join(glob.escape(folder), '**', '*.xml'), recursive=True):
            if '/test/' in path.lower(): continue
            try: p = Poi(path)
            except (ET.ParseError, ValueError) as e: print('cannot read', path, e); continue
            all_[p.name] = p
    return all_


def markers(tile):
    """Plots of a street tile: (width, depth, tags)."""
    def part(k): return tile.props.get(k, '').split('#')
    kinds = tile.props.get('poimarkertype', '').split(','); tags = part('poimarkertags'); out = []
    for i, s in enumerate(part('poimarkersize')):
        if i < len(kinds) and kinds[i].strip().lower() == 'poispawn' and s: v = [int(float(x)) for x in s.split(',')]; out.append((v[0], v[2], tags[i].strip() if i < len(tags) else ''))
    return out


def district(tile): m = re.match(r'rwg_tile_([a-z]+)_', tile); return m.group(1) if m else None


def tiles_of(all_): return {n: p for n, p in all_.items() if n.startswith('rwg_tile_') and p.usable}


def plots(all_, seen=None):
    """How many real buildings fit each kind of plot; seen = number of such plots in the world."""
    kinds = defaultdict(set); sizes = [(25, 25), (42, 42), (60, 60), (100, 100)]
    for n, t in tiles_of(all_).items():
        for w, d, tag in markers(t): kinds[district(n), max(w, d), min(w, d), tag].add(n)
    print(f'{"district":20} {"plot":>9} {"for":14} {"buildings":>9} {"fillers":>8} {"plots":>6}')
    for (dis, w, d, tag) in sorted(kinds):
        rural = dis == 'rural'; least = (w // 2, d // 2) if rural and (w, d) not in sizes else None
        if rural and (w, d) in sizes and sizes.index((w, d)) > 0: s = sizes[sizes.index((w, d)) - 1]; least = (s[0] + 1, s[1] + 1)
        want = {t.strip().lower() for t in tag.split(',') if t.strip()}
        fit = [p for p in all_.values() if p.usable and not p.part and dis in p.tags and p.fits(w, d, least) and (p.tags & want if want else 'has' not in p.tags)]
        print(f'{dis:20} {w:>4}x{d:<4} {tag or "-":14} {sum(p.counts for p in fit):>9} {sum(not p.counts for p in fit):>8} {(seen or {}).get((dis, w, d, tag), "") :>6}')
    wild = [p for p in all_.values() if p.usable and not p.part and 'wilderness' in p.tags]
    print(f'{"wilderness":20} {"any":>9} {"-":14} {sum(p.counts for p in wild):>9} {sum(not p.counts for p in wild):>8}')


def world(folder, all_):
    out = []
    for e in ET.parse(os.path.join(folder, 'prefabs.xml')).getroot():
        n = e.get('name').lower(); x, y, z = (int(v) for v in e.get('position').split(',')); r = int(e.get('rotation')); p = all_.get(n); w, d = (p.size[0], p.size[2]) if p else (0, 0)
        if r & 1: w, d = d, w
        out.append((n, p, x, y, z, w, d, r))
    return out


def picture(path):
    """A grey png as rows from the south, values 0 to 1 of 8 bits or metres of 16."""
    import struct, zlib
    d = open(path, 'rb').read(); w, h, bits, kind = struct.unpack('>IIBB', d[16:26]); i, z = 8, b''
    while i < len(d):
        n = struct.unpack('>I', d[i:i + 4])[0]
        if d[i + 4:i + 8] == b'IDAT': z += d[i + 8:i + 8 + n]
        i += 12 + n
    raw = zlib.decompress(z); step = bits // 8; s = w * step; last = bytearray(s); rows = []
    for y in range(h):
        f = raw[y * (s + 1)]; l = bytearray(raw[y * (s + 1) + 1:(y + 1) * (s + 1)])
        if f == 1:
            for x in range(step, s): l[x] = l[x] + l[x - step] & 255
        elif f == 2: l = bytearray((a + b) & 255 for a, b in zip(l, last))
        elif f == 3:
            for x in range(s): l[x] = l[x] + ((l[x - step] if x >= step else 0) + last[x] >> 1) & 255
        elif f == 4:
            for x in range(s):
                a = l[x - step] if x >= step else 0; b = last[x]; c = last[x - step] if x >= step else 0; q = a + b - c; pa, pb, pc = abs(q - a), abs(q - b), abs(q - c)
                l[x] = l[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c) & 255
        rows.append([l[2 * x] + l[2 * x + 1] / 256 for x in range(w)] if step == 2 else [v / 255 for v in l]); last = l
    return rows[::-1]


def land(folder, real, all_, size):
    water, trees = picture(os.path.join(folder, 'water.png')), picture(os.path.join(folder, 'trees.png')); n = len(water); m = size / n
    dot = lambda g, x, z: g[max(0, min(n - 1, int((z + size / 2) / m)))][max(0, min(n - 1, int((x + size / 2) / m)))]
    def shore(x, z):
        for far in range(0, 400, 8):
            if any(dot(water, x + dx * far, z + dz * far) > 0 for dx, dz in ((1, 0), (.7, .7), (0, 1), (-.7, .7), (-1, 0), (-.7, -.7), (0, -1), (.7, -.7))): return far
        return 999
    wrong = []
    for name, p, x, z, t in real:
        if t: continue
        wood = dot(trees, x, z)
        if re.match('farm|barn|remnant_farm', name) and wood > .5: wrong.append(f'{name} at {x}, {z}: a farm in the woods ({wood:.1f})')
        elif p.tags & {'downtown', 'commercial', 'industrial', 'residential'} and not p.tags & {'wilderness', 'rural', 'gateway'} and not re.match('gas_station|motel|diner|utility_waterworks', name): wrong.append(f'{name} at {x}, {z}: from the city, alone in the wild')
    print(f'{len(wrong)} lone buildings do not belong where they stand'); print('\n'.join('  ' + w for w in wrong[:20]))
    wet = [(n_, x, z, shore(x, z)) for n_, p, x, z, t in real if n_.startswith('docks_') or not t and shore(x, z) <= 80]
    print(f'{len(wet)} places at the water:'); print('\n'.join(f'  {n_} at {x}, {z}: {s} m from its middle to the water' for n_, x, z, s in sorted(wet)))
    return len(wrong)


def main(a):
    drawn = None
    if '--land' in a: i = a.index('--land'); drawn = a[i + 1]; del a[i:i + 2]
    more = [];
    while '--more' in a: i = a.index('--more'); more.append(a[i + 1]); del a[i:i + 2]
    names = None
    if '--names' in a: i = a.index('--names'); names = a[i + 1]; del a[i:i + 2]
    show = '--plots' in a; a = [v for v in a if v != '--plots']
    if not a: print(__doc__); return 2
    all_ = pois([os.path.join(a[0], 'Data', 'Prefabs')] + more)
    print(f'{len(all_)} prefabs, {sum(p.usable and p.counts for p in all_.values())} real buildings the generator may use')
    if len(a) < 2: plots(all_); return 0
    placed = world(a[1], all_); tiles = [t for t in placed if t[0].startswith('rwg_tile_')]; at = {}
    for n, p, x, y, z, w, d, r in tiles: at[x // 150, z // 150] = (n, x, z)
    own, kept = [], os.path.join(a[1], 'day8_tiles.json')          # squares with streets of our own: Day8Core keeps them beside the world
    if os.path.exists(kept): own = [(t['x'], t['z'], t['district'].replace('forest_', '')) for t in json.load(open(kept, encoding='utf-8'))['tiles']]
    def tile(x, z):
        for tx, tz, d in own:
            if tx <= x < tx + 150 and tz <= z < tz + 150: return d
        for n, tx, tz in (at.get((x // 150 + i, z // 150 + j), (None, 0, 0)) for i in (0, -1) for j in (0, -1)):
            if n and tx <= x < tx + 150 and tz <= z < tz + 150: return district(n)
        return None
    seen = Counter()
    for n, p, *_ in tiles:
        for w, d, tag in markers(p) if p else (): seen[district(n), max(w, d), min(w, d), tag] += 1
    if show: plots(all_, seen)
    real = [(n, p, x + w // 2, z + d // 2, tile(x + w // 2, z + d // 2)) for n, p, x, y, z, w, d, r in placed if p and p.counts]
    count = Counter(r[0] for r in real); where = defaultdict(list)
    for r in real: where[r[0]].append(r)
    print(f'{len(placed)} placed, {len(tiles) + len(own)} squares of towns, {len(real)} buildings, {len(count)} different; unknown: {sorted({t[0] for t in placed if not t[1]})[:8]}')
    print('in:', dict(Counter(r[4] or 'wild' for r in real).most_common()))
    # a double is only allowed when no building that fits the same plot stayed unused
    bad = 0; lines = []
    for n, k in count.most_common():
        if k < 2: break
        p = all_[n]; spare = set()
        for r in where[n]:
            dis = r[4] or 'wilderness'
            spare |= {q.name for q in all_.values() if q.usable and q.counts and dis in q.tags and q.name not in count and sorted(q.size[::2]) == sorted(p.size[::2])} if r[4] else {q.name for q in all_.values() if q.usable and q.counts and 'wilderness' in q.tags and q.name not in count}
        near = min(((a[2] - b[2]) ** 2 + (a[3] - b[3]) ** 2) ** .5 for i, a in enumerate(where[n]) for b in where[n][:i])
        if 'trader' in n and near > 1000: continue
        if spare: bad += 1
        lines.append(f'  {k} x {n} ({", ".join(sorted({r[4] or "wild" for r in where[n]}))}), nearest {near:.0f} m' + (f'; {len(spare)} that fit were never used, such as {sorted(spare)[0]}' if spare else '; all that fit were used'))
    print(f'{len(lines)} buildings stand there more than once, {bad} of them while another one that fits was never used'); print('\n'.join(lines[:25]))
    if drawn: bad += land(drawn, real, all_, int(re.search(r'HeightMapSize" value="(\d+)', open(os.path.join(a[1], 'map_info.xml')).read()).group(1)))
    if names: print('\n'.join(f'  {n} at {x}, {z} in {t or "wild"}' for n, p, x, z, t in real if names in n))
    return 1 if bad else 0


if __name__ == '__main__': sys.exit(main(sys.argv[1:]))
