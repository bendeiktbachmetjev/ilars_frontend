"""The two pictures of the Kegel exercises: a seated figure, and its pelvic floor
in close-up, from relaxed to squeezed.

How the app uses them: lib/screens/recommendations/widgets/
pelvic_floor_animation.dart.
"""

import math

import bpy  # first: it brings bmesh and mathutils
import bmesh
import numpy as np
from PIL import Image, ImageDraw

from mannequin import *

# The size of the pictures, about three pixels for one point on the phone.
FIGURE = (416, 640)
CLOSE_UP = 496
GRID = 4  # the close-up is GRID * GRID frames, from relaxed to squeezed


def seated(figure):
    """On a seat, the back upright, the hands on the thighs. Returns the skin,
    and the start, end and turn of each bone."""
    aim = {
        'pelvis': (-0.62, 0, 0.79),
        'spine_01': (0.10, 0, 1), 'spine_02': (0.05, 0, 1), 'spine_03': (0, 0, 1),
        'neck_01': (0.24, 0, 1), 'head': (0, 0, 1),
    }
    for s, y in SIDES:
        aim |= {f'thigh_{s}': (1, y * 0.10, -0.03), f'calf_{s}': (0, 0, -1),
                f'foot_{s}': (0.93, y * 0.05, -0.42), f'ball_{s}': (1, y * 0.03, 0)}
    start, _, _ = figure.joints(aim)
    hip = start['thigh_l']
    for s, y in SIDES:
        wrist = hip[0] + 0.20, y * 0.135, hip[2] + 0.105
        aim |= figure.reach(start, f'upperarm_{s}', f'lowerarm_{s}', wrist, (-0.55, y * 0.55, -0.4))
        aim |= {f'hand_{s}': (1, -y * 0.10, -0.16),
                f'thumb_01_{s}': (1, -y * 0.5, -0.15), f'thumb_02_{s}': (1, -y * 0.25, -0.2),
                f'thumb_03_{s}': (1, -y * 0.1, -0.2)}
        for finger in FINGERS:
            for k in (1, 2, 3):
                aim[f'{finger}_0{k}_{s}'] = (1, -y * 0.05, -0.20 - 0.05 * k)
    start, end, turn = figure.joints(aim)
    return figure.skin(start, turn), start, end, turn


def add_mannequin(figure, pose, seat, detail, rounds):
    skin, start, end, turn = pose
    points = skin.copy()
    lies_flat(points, seat, points[:, 0] < start['calf_l'][0] - 0.09)
    o = add_closed_skin(figure, points, start, turn, detail)
    soften(o, start, end, rounds, np.clip((vertices(o)[:, 2] - start['neck_01'][2] + 0.01) / 0.04, 0, 1))
    low, high = skin[np.unique(np.concatenate(figure.faces)), 2].min(), skin[:, 2].max()

    def height(nodes, link):
        where, split = nodes.new('ShaderNodeNewGeometry'), nodes.new('ShaderNodeSeparateXYZ')
        scale = nodes.new('ShaderNodeMapRange')
        scale.inputs['From Min'].default_value, scale.inputs['From Max'].default_value = low, high
        link(where.outputs['Position'], split.inputs[0])
        link(split.outputs['Z'], scale.inputs['Value'])
        return scale.outputs[0]

    o.data.materials.append(skin_material(height))
    return o


# ---- The figure ------------------------------------------------------------


def render_figure(figure, pose, path, samples):
    skin, start, _, _ = pose
    body = skin[np.unique(np.concatenate(figure.faces))]
    low, high = body.min(0), body.max(0)
    hip, floor = start['thigh_l'], low[2]
    seat = hip[2] - 0.080
    new_scene(*FIGURE, samples)
    add_mannequin(figure, pose, seat, detail=0.005, rounds=16)
    add_ground(floor)
    add_chair(hip[0] + 0.02, floor, seat)

    middle = (low + high) / 2 + [-0.055, 0, -0.012]
    add_light(middle * [1, 1, 0] + [0.6, -2.6, floor + 3.2], middle, 62, 2.2)
    add_light(middle * [1, 1, 0] + [-2.4, -1.0, floor + 1.6], middle, 18, 2.0, '#BFD4FF')
    turn = math.radians(18)
    add_camera(middle + [7 * math.sin(turn), -7 * math.cos(turn), 1.1], middle, 1.40)
    render(path)


# ---- The close-up ----------------------------------------------------------
# Lines are drawn in the middle plane of the body, in centimetres from the hip
# joint: x to the front, z up. `s` is the squeeze, 0 relaxed to 1 squeezed.


def curve(points, n):
    """A smooth line (Catmull-Rom) through the points."""
    p = np.array(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for u in np.linspace(0, len(p) - 3, n):
        i = min(int(u), len(p) - 4)
        t, (a, b, c, d) = u - i, p[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3))
    return np.array(out)


def mix(relaxed, squeezed, s):
    return np.array(relaxed) * (1 - s) + np.array(squeezed) * s


def across(line):
    """Unit vectors at right angles to the line."""
    t = np.gradient(line, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    return np.stack([-t[:, 1], t[:, 0]], 1)


def lofted(line, rings):
    """A surface through closed rings; each has (across, depth) points."""
    n, k, _ = rings.shape
    v = np.empty((n, k, 3))
    v[..., [0, 2]] = line[:, None] + across(line)[:, None] * rings[..., :1]
    v[..., 1] = rings[..., 1]
    faces = [[i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j]
             for i in range(n - 1) for j in range(k)]
    return v.reshape(-1, 3), [*faces, list(range(k))[::-1], [(n - 1) * k + j for j in range(k)]]


def rod(line, radius, depth):
    """A solid rod with round ends; `depth` is its radius towards the viewer."""
    ends = np.sin(np.linspace(math.pi / 2, 0, 10, endpoint=False))
    small = np.maximum(np.sqrt(1 - ends**2), 0.02)

    def cap(end, before, r):
        return end + (end - before) / np.linalg.norm(end - before) * (ends * r)[:, None]

    line = np.vstack([cap(line[0], line[1], radius[0]), line, cap(line[-1], line[-2], radius[-1])[::-1]])
    a, b = (np.concatenate([r[0] * small, r, r[-1] * small[::-1]]) for r in (radius, depth))
    turn = np.linspace(0, 2 * math.pi, 40, endpoint=False)
    return lofted(line, np.stack([a[:, None] * np.cos(turn), b[:, None] * np.sin(turn)], -1))


def bowel(s):
    """The bowel cut open lengthwise. Also says which faces are inside."""
    line = curve(mix(
        [(4, 17), (2, 12.6), (-1.3, 9), (-3, 5.6), (-2.5, 2), (-0.6, -0.9), (0.35, -2.9), (0, -4.7), (-0.55, -6.35)],
        [(4, 17), (2, 12.6), (-1.3, 9), (-3, 5.8), (-2.35, 2.8), (-0.1, 0.6), (1.15, -1.35), (0.55, -3.8), (-0.5, -6.2)],
        s), 150)
    # Round the bend, or the walls would cross in it.
    bell = np.exp(-0.5 * (np.arange(-15, 16) / 5) ** 2)
    longer = np.vstack([2 * line[0] - line[15:0:-1], line, 2 * line[-1] - line[-2:-17:-1]])
    line = np.stack([np.convolve(x, bell / bell.sum(), 'valid') for x in longer.T], 1)
    along, at = np.linspace(0, 1, 150), [0, 0.35, 0.60, 0.72, 0.80, 0.88, 0.95, 1]
    outer = np.interp(along, at, mix([1.75, 1.85, 1.95, 1.62, 1.07, 0.81, 0.81, 0.92],
                                     [1.75, 1.85, 2.0, 1.6, 0.85, 0.62, 0.62, 0.72], s))
    inner = np.interp(along, at, mix([1.35, 1.45, 1.55, 1.22, 0.64, 0.28, 0.26, 0.40],
                                     [1.35, 1.45, 1.6, 1.15, 0.30, 0.015, 0.015, 0.10], s))
    half, lip = np.linspace(-math.pi / 2, math.pi / 2, 18), np.linspace(0, math.pi, 8)[1:-1]
    rings = []
    for o, i in zip(outer, inner):
        w, m = (o - i) / 2, (o + i) / 2
        rings.append(np.vstack([
            np.stack([o * np.sin(half), o * np.cos(half) - o], 1),
            np.stack([m + w * np.cos(lip), -w * np.sin(lip) - o], 1),
            np.stack([-i * np.sin(half), i * np.cos(half) - o], 1),
            np.stack([-m + w * np.cos(lip), -w * np.sin(lip) - o], 1)]))
    inside = [23 <= j < 41 for _ in range(149) for j in range(48)] + [False, False]
    return *lofted(line, np.array(rings)), inside


def muscles(s):
    """The pelvic floor before and behind the outlet of the bowel."""
    along = np.linspace(0, 1, 70)
    front = curve(mix([(6.9, -2.3), (5, -3.05), (3.3, -3.55), (2.1, -4.2), (1.45, -5.2), (0.85, -6.25)],
                      [(6.9, -2.1), (5.4, -1.95), (4, -2), (2.85, -2.6), (1.95, -3.95), (0.95, -5.75)], s), 70)
    back = curve(mix([(-3.15, -2.35), (-2.45, -2.75), (-1.55, -3.4), (-1.3, -4.5), (-1.65, -5.5), (-2.1, -6.25)],
                     [(-3.2, -2.05), (-2.2, -1.75), (-1, -1.95), (-0.5, -3.1), (-1.05, -4.6), (-1.9, -5.8)], s), 70)
    thick = [np.interp(along, at, mix(relaxed, squeezed, s)) for at, relaxed, squeezed in (
        ([0, 0.3, 0.6, 0.85, 1], [0.42, 0.50, 0.62, 0.55, 0.36], [0.5, 0.74, 0.95, 0.82, 0.42]),
        ([0, 0.25, 0.55, 0.85, 1], [0.34, 0.46, 0.56, 0.52, 0.34], [0.42, 0.72, 0.92, 0.80, 0.40]))]
    return [rod(line, r, r * 1.25) for line, r in zip((front, back), thick)]


def bones_of_pelvis():
    """The pubic bone; the sacrum with the tail bone, grooved into segments."""
    pubis = curve([(9, 1), (8.3, -0.6), (7.4, -2)], 40)
    sacrum = curve([(-3.9, 11.6), (-5, 9), (-5.85, 6), (-6.15, 3.2), (-5.7, 1), (-4.65, -0.85), (-3.4, -2.15)], 160)
    u = np.linspace(0, 1, 160)
    r = np.interp(u, [0, 0.25, 0.5, 0.75, 1], [1.5, 1.3, 0.98, 0.62, 0.36])
    for groove in (0.24, 0.42, 0.56, 0.68, 0.79, 0.88):
        r *= 1 - 0.13 * np.exp(-((u - groove) / 0.012) ** 2)
    return [rod(pubis, np.interp(np.linspace(0, 1, 40), [0, 0.5, 1], [0.95, 1.12, 0.85]), np.full(40, 1.1)),
            rod(sacrum, r, r * 1.1)]


def cut_in_half(o):
    """Takes away the half nearer to the viewer. Returns the edge of the cut
    as one smooth closed line (x, z)."""
    loops = []

    def cut(bm):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:],
                               plane_co=(0, 0, 0), plane_no=(0, 1, 0), clear_inner=True)
        left = {e for e in bm.edges if e.is_boundary}
        while left:
            loop = list(left.pop().verts)
            while edge := next((e for e in loop[-1].link_edges if e in left), None):
                left.discard(edge)
                loop.append(edge.other_vert(loop[-1]))
            loops.append(np.array([(p.co.x, p.co.z) for p in loop]))

    edit(o, cut)
    p = max(loops, key=len)
    p = np.vstack([p, p[:1]])
    far = np.insert(np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1)), 0, 0)
    n = int(far[-1] / 0.002)  # a point every two millimetres
    even = np.stack([np.interp(np.linspace(0, far[-1], n, endpoint=False), far, x) for x in p.T])
    bell = np.exp(-0.5 * (np.minimum(np.arange(n), n - np.arange(n)) / 9) ** 2)
    return np.fft.ifft(np.fft.fft(even) * np.fft.fft(bell / bell.sum())).real.T


def grown(loop, by):
    """The closed line moved outwards."""
    t = np.roll(loop, -1, 0) - np.roll(loop, 1, 0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    x, z = loop.T
    turns = np.sign(np.sum(x * np.roll(z, -1) - np.roll(x, -1) * z))
    return loop + np.stack([t[:, 1], -t[:, 0]], 1) * by * turns


def add_plate(loop, back, front, edge, *materials):
    """A flat plate with a bevelled edge; it reaches from y=back to y=front."""
    n = len(loop)
    v = [(x, y, z) for ring, y in ((loop, back), (loop, front + edge), (grown(loop, -edge), front)) for x, z in ring]
    faces = [[k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i] for k in (0, 1) for i in range(n)]
    o = add_mesh('plate', v, [*faces, [2 * n + i for i in range(n)]], *materials, smooth=False)

    def close(bm):
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    edit(o, close)


def render_close_up(figure, pose, folder, samples):
    hip = pose[1]['thigh_l']
    new_scene(CLOSE_UP, CLOSE_UP, samples)
    body = add_mannequin(figure, pose, hip[2] - 0.075, detail=0.004, rounds=22)
    skin = body.data.materials[0]
    loop = cut_in_half(body)
    add_plate(grown(loop, 0.0032), 0.045, -0.002, 0.0015, skin)
    add_plate(grown(loop, -0.0045), 0, -0.0035, 0.0006, material('cut', '#DDD7FB', 0.75))

    def place(shape, y, *materials):
        v, faces = shape
        return add_mesh('organ', v * 0.01 + [hip[0], y, hip[2]], faces, *materials)

    bone, wall = material('bone', '#FBF3E4', 0.5), material('wall', '#F29DBF', 0.38)
    inside, muscle = material('inside', '#C9558A', 0.5), material('muscle', '#F0793F', 0.38)
    for shape in bones_of_pelvis():
        place(shape, -0.0035, bone)

    middle = np.array([hip[0] + 0.010, 0, hip[2] - 0.004])
    add_light(middle + [0.25, -0.8, 0.75], middle, 6.0, 0.5)
    add_light(middle + [-0.6, -0.6, 0.2], middle, 1.6, 0.5, '#BFD4FF')
    add_camera(middle + [0.25, -2.0, 0.25], middle, 0.20)

    surface = muscle.node_tree.nodes['Principled BSDF'].inputs
    surface['Emission Color'].default_value = color('#FF6A2A')
    moving = []
    for k in range(GRID * GRID):
        s = k / (GRID * GRID - 1)
        for o in moving:
            bpy.data.objects.remove(o)
        v, faces, is_inside = bowel(s)
        tube = place((v, faces), -0.0035, wall, inside)
        tube.data.polygons.foreach_set('material_index', np.array(is_inside, 'i'))
        moving = [tube, *(place(shape, -0.0075, muscle) for shape in muscles(s))]
        surface['Base Color'].default_value = mix(color('#EFA27B'), color('#F26B2B'), s)
        surface['Emission Strength'].default_value = 0.02 + 0.22 * s
        render(folder / f'{k}.png')


def pack_close_up(folder, path):
    n = CLOSE_UP
    circle = Image.new('L', (2 * n, 2 * n))
    ImageDraw.Draw(circle).ellipse([-4, -4, 2 * n + 3, 2 * n + 3], fill=255)
    circle = circle.resize((n, n), Image.LANCZOS)
    sheet = Image.new('RGB', (GRID * n, GRID * n), 'white')
    for k in range(GRID * GRID):
        frame = Image.new('RGBA', (n, n), 'white')
        frame.alpha_composite(Image.open(folder / f'{k}.png').convert('RGBA'))
        sheet.paste(frame.convert('RGB'), (k % GRID * n, k // GRID * n), circle)
    sheet.save(path, quality=84, method=6)


def render_kegel(figure, folder, out, draft):
    pose = seated(figure)
    render_figure(figure, pose, folder / 'figure.png', 8 if draft else 64)
    with_soft_edges(folder / 'figure.png').save(out / 'kegel.webp', quality=88, method=6)
    render_close_up(figure, pose, folder, 4 if draft else 32)
    pack_close_up(folder, out / 'kegel_close_up.webp')
