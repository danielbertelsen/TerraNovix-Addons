"""Shapes, joints and clips to .glb. A shape is a tube through rings (x, y, z, width, height), so bodies, limbs, horns and tufts are
all made the same way. The figure is one mesh on a skeleton with one material: one draw call, however many joints it has. Only the
kind "wool" gets a texture of its own (number 2), so the game can change it when the animal is shorn. The kind "gear" does
too, but the model carries it see-through (a saddle): `save` leaves the real picture in `self.gear`, for the game to swap in.
x right, y up, -z forward, 1 unit = 1 block. Rotations in degrees round x, y, z; positive x lifts a head and swings a leg forward.
Feet are placed, not swung: a pose may give "feet", and the hip and knee are worked out from where the foot is (see `solve`)."""
import io, json, math, random, struct
from PIL import Image

TILE, PX = 48, 32  # pixels per colour in the texture, pixels per block
sub = lambda a, b: [a[i] - b[i] for i in range(3)]
add = lambda a, b: [a[i] + b[i] for i in range(3)]
mul = lambda a, k: [v * k for v in a]
dot = lambda a, b: sum(a[i] * b[i] for i in range(3))
cross = lambda a, b: [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
length = lambda a: math.sqrt(dot(a, a))


def unit(a):
    n = length(a)
    return [v / n for v in a] if n > 1e-9 else [0, 1, 0]


def quat(x, y, z):
    x, y, z = (math.radians(v) / 2 for v in (x, y, z))
    qx, qy, qz = (math.sin(x), 0, 0, math.cos(x)), (0, math.sin(y), 0, math.cos(y)), (0, 0, math.sin(z), math.cos(z))
    def m(a, b):
        return (a[3] * b[0] + a[0] * b[3] + a[1] * b[2] - a[2] * b[1], a[3] * b[1] - a[0] * b[2] + a[1] * b[3] + a[2] * b[0],
                a[3] * b[2] + a[0] * b[1] - a[1] * b[0] + a[2] * b[3], a[3] * b[3] - a[0] * b[0] - a[1] * b[1] - a[2] * b[2])
    return m(m(qy, qx), qz)


def turn(q, v):
    t = mul(cross(q[:3], v), 2)
    return add(v, add(mul(t, q[3]), cross(q[:3], t)))


def qmul(a, b):
    v = add(add(mul(b[:3], a[3]), mul(a[:3], b[3])), cross(a[:3], b[:3]))
    return (*v, a[3] * b[3] - dot(a[:3], b[:3]))


back = lambda q: (-q[0], -q[1], -q[2], q[3])
REST = (0, 0, 0)


class Model:
    def __init__(self, name, scale=1.0):
        self.name, self.k = name, scale
        self.joints, self.faces, self.tiles, self.clips, self.legs, self.solids = {}, [], [], [], {}, []
        self.rng = random.Random(name)
        self.joint("Body", None, (0, 0, 0))

    def joint(self, name, parent, at):
        self.joints[name] = (parent, mul(at, self.k))

    def leg(self, name, ball, bend):
        """Makes joints `name`, `name`Low and `name`Foot a leg that `solve` can place. `ball`: where the foot meets the ground.
        `bend`: which way the knee points, -1 forward, 1 back."""
        self.legs[name] = (mul(ball, self.k), bend)

    def tile(self, color, kind):
        if (color, kind) not in self.tiles:
            self.tiles.append((color, kind))
        return self.tiles.index((color, kind))

    def tube(self, joint, rings, color, kind="fur", cut=0.28, belly=None, back=None, glow=False, bend=None):
        """A tube through the rings; `cut` is how much of each corner is taken off. Faces that point down get `belly`, up `back`.
        `bend` = (joint, axis, a, b): from a to b along the axis (0 x, 1 y, 2 z) the tube goes over to that joint."""
        k = self.k
        rings = [[v * k for v in r] for r in rings]
        if bend:
            bend = (bend[0], bend[1], bend[2] * k, bend[3] * k)
        self._tube(joint, rings, color, kind, cut, belly, back, glow, bend)

    def _tube(self, joint, rings, color, kind, cut, belly, back, glow, bend=None):
        loops, n = [], len(rings)
        for i, r in enumerate(rings):
            t = unit(sub(rings[min(i + 1, n - 1)], rings[max(i - 1, 0)]))
            side = (1, 0, 0) if abs(t[0]) < 0.8 else (0, 0, 1)
            u = unit(sub(side, mul(t, dot(side, t))))
            v = cross(t, u)
            w, h = r[3] / 2, r[4] / 2
            c = min(w, h) * 2 * cut
            pts = [(-w, -h), (w, -h), (w, h), (-w, h)] if cut == 0 else \
                [(-w + c, -h), (w - c, -h), (w, -h + c), (w, h - c), (w - c, h), (-w + c, h), (-w, h - c), (-w, -h + c)]
            loops.append([add(r[:3], add(mul(u, a), mul(v, b))) for a, b in pts])
        m = len(loops[0])
        if not bend and kind != "gear":  # gear may be see-through, so it never hides what is under it
            self.solids += [(joint, len(self.faces), a, b) for a, b in zip(loops, loops[1:])]
        for a, b in zip(loops, loops[1:]):
            for i in range(m):
                j = (i + 1) % m
                self.face(joint, [a[i], a[j], b[j], b[i]], color, kind, belly, back, glow, bend)
        self.face(joint, loops[0][::-1], color, kind, belly, back, glow, bend)
        self.face(joint, loops[-1], color, kind, belly, back, glow, bend)

    def face(self, joint, pts, color, kind, belly=None, back=None, glow=False, bend=None):
        nor = [0, 0, 0]
        for i in range(1, len(pts) - 1):
            nor = add(nor, cross(sub(pts[i], pts[0]), sub(pts[i + 1], pts[0])))
        if length(nor) < 1e-7:
            return
        nor = unit(nor)
        if belly and nor[1] < -0.35:
            color = belly
        if back and nor[1] > 0.6:
            color = back
        self.faces.append((joint, pts, nor, self.tile(color, "glow" if glow else kind), bend))

    def box(self, joint, at, size, color, kind="skin", glow=False):
        x, y, z = at
        w, h, d = size
        k = self.k
        self._tube(joint, [[x * k, y * k, (z + d / 2) * k, w * k, h * k], [x * k, y * k, (z - d / 2) * k, w * k, h * k]], color, kind, 0, None, None, glow)

    def spike(self, joint, a, b, w, h, color, kind="fur"):
        """A tuft of fur, a claw or a tooth: from a thick root to a point (four triangles)."""
        k = self.k
        a, b = mul(a, k), mul(b, k)
        t = unit(sub(b, a))
        side = (1, 0, 0) if abs(t[0]) < 0.8 else (0, 0, 1)
        u = unit(sub(side, mul(t, dot(side, t))))
        v = cross(t, u)
        root = [add(a, add(mul(u, x * w * k / 2), mul(v, y * h * k / 2))) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for i in range(4):
            self.face(joint, [root[i], root[(i + 1) % 4], b], color, kind)

    def cull(self):
        """Takes away the faces that lie wholly inside another shape on the same joint: nobody ever sees them."""
        planes = {}
        for joint, first, a, b in self.solids:
            mid = mul([sum(c) for c in zip(*(a + b))], 1 / len(a + b))
            ps = []
            quads = [[a[i], a[(i + 1) % len(a)], b[(i + 1) % len(a)], b[i]] for i in range(len(a))] + [a[::-1], b]
            for q in quads:
                n = [0, 0, 0]
                for i in range(1, len(q) - 1):
                    n = add(n, cross(sub(q[i], q[0]), sub(q[i + 1], q[0])))
                if length(n) > 1e-9:
                    n = unit(n)
                    d = min(dot(n, p) for p in q)
                    if dot(n, mid) > d:  # the caps may be wound either way
                        n, d = mul(n, -1), -max(dot(n, p) for p in q)
                    ps.append((n, d))
            planes.setdefault(joint, []).append(ps)
        eps = 0.002 * self.k
        def hidden(f):
            return not f[4] and any(all(dot(n, p) < d - eps for n, d in ps for p in f[1]) for ps in planes.get(f[0], []))
        self.faces = [f for f in self.faces if not hidden(f)]

    # --- the feet ----------------------------------------------------------------------------------------------------------------
    def place(self, pose, name):
        """Where the joint stands and how it is turned in this pose: (point, quaternion), in the model's own space."""
        parent, at = self.joints[name]
        q = quat(*pose.get(name, REST))
        if parent is None:
            return add(at, mul(pose.get("at", REST), self.k)), q
        p, pq = self.place(pose, parent)
        return add(p, turn(pq, sub(at, self.joints[parent][1]))), qmul(pq, q)

    def solve(self, pose):
        """Turns "feet": { leg: (z, y, pitch) }, how far the foot is from its place at rest and how it tips, into joint angles.
        Legs that are not named stand still on the ground."""
        feet = pose.pop("feet", None)
        if feet is None:
            return pose
        ang = lambda v: math.atan2(v[2], v[1])
        for name, (ball, bend) in self.legs.items():
            dz, dy, pitch = feet.get(name, REST)
            hip, knee, foot = (self.joints[name + j][1] for j in ("", "Low", "Foot"))
            goal = add(add(ball, mul((0, dy, dz), self.k)), turn(quat(pitch, 0, 0), sub(foot, ball)))
            parent = self.joints[name][0]
            p, q = self.place(pose, parent)
            pin = sub(hip, self.joints[parent][1])
            to = sub(turn(back(q), sub(goal, p)), pin)
            a, b = sub(knee, hip), sub(foot, knee)
            la, lb = math.hypot(a[1], a[2]), math.hypot(b[1], b[2])
            d = max(abs(la - lb) + 1e-4, min(la + lb - 1e-4, math.hypot(to[1], to[2])))
            way = ang(to)
            one = way + bend * math.acos(max(-1, min(1, (la * la + d * d - lb * lb) / (2 * la * d)))) * -1
            end = (0, d * math.cos(way), d * math.sin(way))
            two = ang(sub(end, (0, la * math.cos(one), la * math.sin(one))))
            t1, t2 = math.degrees(one - ang(a)), math.degrees(two - ang(b))
            lean = math.degrees(ang(turn(q, (0, 1, 0))))
            wrap = lambda v: (v + 180) % 360 - 180
            out = math.degrees(math.asin(max(-0.5, min(0.5, (to[0] - foot[0] + hip[0]) / d))))  # the foot stays put when the hips sway
            pose[name], pose[name + "Low"], pose[name + "Foot"] = (wrap(t1), 0, out), (wrap(t2 - t1), 0, 0), (wrap(pitch - lean - t2), 0, -out)
        return pose

    def clip(self, name, seconds, fn, keys=13):
        """`fn(t)` with t from 0 to 1 gives { joint: (x, y, z) degrees }, "at": (x, y, z), the place of the body, and "feet" (`solve`)."""
        self.clips.append((name, seconds, fn, keys))

    # --- the texture -------------------------------------------------------------------------------------------------------------
    def atlas(self, tiles):
        cols = max(1, math.ceil(math.sqrt(len(tiles))))
        size = 1
        while size < cols * TILE:
            size *= 2
        img = Image.new("RGB", (size, size))
        px = img.load()
        for n, (color, kind) in enumerate(tiles):
            rng = random.Random("%s%s" % (color, kind))
            base = [int(color[i:i + 2], 16) for i in (1, 3, 5)]
            shade = [[rng.uniform(-1, 1) * {"fur": 0.05, "skin": 0.035, "stone": 0.07, "cloth": 0.05, "horn": 0.05, "scale": 0.04, "wool": 0.03, "gear": 0.035, "glow": 0}[kind] for _ in range(TILE)] for _ in range(TILE)]
            def mark(x, y, v):
                shade[y % TILE][x % TILE] += v
            if kind == "fur":
                for _ in range(190):
                    x, y, v = rng.randrange(TILE), rng.randrange(TILE), rng.choice((-0.16, -0.1, 0.09, 0.14))
                    for i in range(rng.randint(3, 7)):
                        mark(x + (i // 4), y + i, v)
            elif kind == "skin":
                for _ in range(26):
                    x, y, v, r = rng.randrange(TILE), rng.randrange(TILE), rng.choice((-0.1, -0.06, 0.06)), rng.randint(1, 3)
                    for a in range(-r, r + 1):
                        for b in range(-r, r + 1):
                            if a * a + b * b <= r * r:
                                mark(x + a, y + b, v)
            elif kind == "stone":
                for _ in range(16):
                    x, y = rng.randrange(TILE), rng.randrange(TILE)
                    for i in range(rng.randint(6, 16)):
                        mark(x, y, -0.2), mark(x + 1, y + 1, 0.08)
                        x, y = x + rng.choice((0, 1, 1)), y + rng.choice((-1, 0, 1, 1))
            elif kind == "cloth":
                for y in range(TILE):
                    for x in range(TILE):
                        shade[y][x] += (0.05 if (x + y) % 2 else -0.05)
                for _ in range(8):
                    x, y = rng.randrange(TILE), rng.randrange(TILE)
                    for i in range(rng.randint(8, 24)):
                        mark(x, y + i, -0.12)
            elif kind == "wool":  # round curls, dark between them
                for _ in range(80):
                    x, y, r = rng.randrange(TILE), rng.randrange(TILE), rng.choice((3, 4, 4, 5))
                    for a in range(-r, r + 1):
                        for b in range(-r, r + 1):
                            d = math.hypot(a, b) / r
                            if d <= 1:
                                shade[(y + b) % TILE][(x + a) % TILE] = 0.07 - 0.2 * d ** 3 - 0.03 * (a + b) / r
            elif kind == "horn":
                for y in range(TILE):
                    v = 0.08 * math.sin(y * 1.3)
                    for x in range(TILE):
                        shade[y][x] += v
            elif kind == "scale":
                for y in range(TILE):
                    for x in range(TILE):
                        shade[y][x] += -0.14 if (y % 4 == 0 or (x + (y // 4 % 2) * 2) % 4 == 0) else 0.04
            ox, oy = n % cols * TILE, n // cols * TILE
            for y in range(TILE):
                for x in range(TILE):
                    px[ox + x, oy + y] = tuple(max(0, min(255, round(c * (1 + shade[y][x])))) for c in base)
        return img, cols, size

    # --- the file ----------------------------------------------------------------------------------------------------------------
    def save(self, path):
        self.cull()
        own = ("wool", "gear")  # a texture of its own
        parts = [p for p in ([t for t in self.tiles if t[1] not in own], [t for t in self.tiles if t[1] in own]) if p]
        maps = [self.atlas(p) for p in parts]
        self.faces.sort(key=lambda f: self.tiles[f[3]][1] in own)
        data, views, accs = bytearray(), [], []

        def put(raw):
            views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw)})
            data.extend(raw + b"\0" * (-len(raw) % 4))
            return len(views) - 1

        def acc(values, fmt, kind, comp=5126, **more):
            rows = [v if isinstance(v, (list, tuple)) else (v,) for v in values]
            a = {"bufferView": put(b"".join(struct.pack(fmt, *v) for v in rows)), "componentType": comp, "count": len(rows), "type": kind, **more}
            if more.pop("lim", None):
                del a["lim"]
                a["min"], a["max"] = [min(c) for c in zip(*rows)], [max(c) for c in zip(*rows)]
            accs.append(a)
            return len(accs) - 1

        def picture(im):
            png = io.BytesIO()
            im.save(png, "PNG", optimize=True)
            images.append({"bufferView": put(png.getvalue()), "mimeType": "image/png"})
            return {"index": len(images) - 1}

        names, images = list(self.joints), []
        pos, nor, uv, bones, weights, runs = [], [], [], [], [], [[] for _ in parts]
        for joint, pts, n, t, bend in self.faces:
            first, part = len(pos), next(i for i, p in enumerate(parts) if self.tiles[t] in p)
            t, (_, cols, size) = parts[part].index(self.tiles[t]), maps[part]
            e = unit(sub(pts[1], pts[0]))
            f = cross(n, e)
            flat = [(dot(sub(p, pts[0]), e) * PX, dot(sub(p, pts[0]), f) * PX) for p in pts]
            lo = [min(c) for c in zip(*flat)]
            ext = [max(c) - l for c, l in zip(zip(*flat), lo)]
            room = TILE - 3
            fit = min(1, room / max(ext + [0.01]))
            off = [self.rng.uniform(0, room - v * fit) for v in ext]
            for p, q in zip(pts, flat):
                pos.append(p), nor.append(n)
                x, y = ((q[i] - lo[i]) * fit + off[i] + 1.5 for i in (0, 1))
                uv.append(((t % cols * TILE + x) / size, (t // cols * TILE + y) / size))
                k = 0
                if bend:
                    k = max(0, min(1, (p[bend[1]] - bend[2]) / (bend[3] - bend[2])))
                    k = round(255 * k * k * (3 - 2 * k))
                bones.append((names.index(joint), names.index(bend[0]) if k else 0, 0, 0)), weights.append((255 - k, k, 0, 0))
            for i in range(1, len(pts) - 1):
                runs[part] += [first, first + i, first + i + 1]
        shape = {"POSITION": acc(pos, "<3f", "VEC3", lim=True), "NORMAL": acc(nor, "<3f", "VEC3"), "TEXCOORD_0": acc(uv, "<2f", "VEC2"),
                 "JOINTS_0": acc(bones, "<4B", "VEC4", 5121), "WEIGHTS_0": acc(weights, "<4B", "VEC4", 5121, normalized=True)}
        prims = [{"attributes": shape, "indices": acc(idx, "<H", "SCALAR", 5123), "material": i} for i, idx in enumerate(runs)]
        nodes = []
        for name in names:
            parent, at = self.joints[name]
            node = {"name": name, "translation": sub(at, self.joints[parent][1] if parent else REST)}
            kids = [names.index(c) for c in names if self.joints[c][0] == name]
            nodes.append({**node, "children": kids} if kids else node)
        binds = [(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, *mul(self.joints[n][1], -1), 1) for n in names]
        skin = {"joints": list(range(len(names))), "skeleton": 0, "inverseBindMatrices": acc(binds, "<16f", "MAT4")}
        nodes += [{"name": "Mesh", "mesh": 0, "skin": 0}, {"name": self.name, "children": [0, len(names)]}]
        anims = []
        for cname, secs, fn, keys in self.clips:
            ts = [i / (keys - 1) for i in range(keys)]
            poses = [self.solve(fn(t)) for t in ts]
            time = acc([t * secs for t in ts], "<f", "SCALAR", lim=True)
            ch, sa = [], []
            for name in names:
                if any(name in p for p in poses):
                    turns = [quat(*p.get(name, REST)) for p in poses]
                    for i in range(1, len(turns)):  # the short way round
                        if sum(a * b for a, b in zip(turns[i], turns[i - 1])) < 0:
                            turns[i] = tuple(-v for v in turns[i])
                    sa.append({"input": time, "output": acc(turns, "<4f", "VEC4")})
                    ch.append({"sampler": len(sa) - 1, "target": {"node": names.index(name), "path": "rotation"}})
            if any("at" in p for p in poses):
                sa.append({"input": time, "output": acc([add(self.joints["Body"][1], mul(p.get("at", REST), self.k)) for p in poses], "<3f", "VEC3")})
                ch.append({"sampler": len(sa) - 1, "target": {"node": 0, "path": "translation"}})
            anims.append({"name": cname, "channels": ch, "samplers": sa})
        mats = []
        for part, (img, cols, _) in zip(parts, maps):
            if part[0][1] == "gear":
                self.gear, img = img, Image.new("RGBA", img.size)
            mat = {"name": self.name, "pbrMetallicRoughness": {"baseColorTexture": picture(img), "metallicFactor": 0, "roughnessFactor": 0.95}}
            if any(kind == "glow" for _, kind in part):
                dark = Image.new("RGB", img.size)
                for n, (_, kind) in enumerate(part):
                    if kind == "glow":
                        box = (n % cols * TILE, n // cols * TILE, (n % cols + 1) * TILE, (n // cols + 1) * TILE)
                        dark.paste(img.crop(box), box[:2])
                mat.update({"emissiveTexture": picture(dark), "emissiveFactor": [1, 1, 1]})
            if part[0][1] == "gear":
                mat["alphaMode"] = "MASK"
            mats.append(mat)
        doc = {"asset": {"version": "2.0", "generator": "TerraNovix sculpt.py"}, "scene": 0, "scenes": [{"nodes": [len(nodes) - 1]}], "nodes": nodes,
               "meshes": [{"primitives": prims}], "skins": [skin], "materials": mats, "accessors": accs, "bufferViews": views,
               "buffers": [{"byteLength": len(data)}], "images": images, "textures": [{"source": i, "sampler": 0} for i in range(len(images))],
               "samplers": [{"magFilter": 9728, "minFilter": 9987}], "animations": anims}
        js = json.dumps(doc, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        body = struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(data), 0x004E4942) + bytes(data)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 12 + len(body)) + body)
        return sum(map(len, runs)) // 3
