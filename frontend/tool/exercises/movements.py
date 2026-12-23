"""The frames of walking, of sitting down on a chair and of squeezing a ball, and
the park behind the walking figure.

How the app uses them: lib/screens/recommendations/widgets/
exercise_animation.dart.
"""

import math

import bpy  # first: it brings bmesh and mathutils
import bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc
from PIL import Image

from mannequin import *


# ---- The moving mannequin --------------------------------------------------


def make_toy(figure):
    """The mannequin as one closed skin whose points stay the same while it
    moves, so nothing flickers. The fingers lie together like in a mitten."""
    aim = {}
    for s, _ in SIDES:
        base = {f: figure.bones[f'{f}_01_{s}'][1] for f in FINGERS}
        way = figure.bones[f'middle_01_{s}'][2] - base['middle']
        way = way / np.linalg.norm(way)
        for f in FINGERS:
            aside = base[f] - base['middle']
            for k in (1, 2, 3):
                aim[f'{f}_0{k}_{s}'] = way - 3 * (aside - way * (aside @ way))
        for k in (1, 2, 3):
            _, head, tail = figure.bones[f'thumb_0{k}_{s}']
            aim[f'thumb_0{k}_{s}'] = way + (tail - head) / np.linalg.norm(tail - head)
    start, end, turn = figure.joints(aim)
    skin = figure.skin(start, turn)
    new_scene(8, 8, 1)
    o = add_closed_skin(figure, skin, start, turn, detail=0.006)
    hands = np.zeros(len(o.data.vertices))
    for s, _ in SIDES:
        away = np.linalg.norm(vertices(o) - end[f'middle_01_{s}'], axis=1)
        hands = np.maximum(hands, np.clip((0.12 - away) / 0.04, 0, 1))
    modify(o, 'SMOOTH', hands, factor=0.5, iterations=10)

    # Each point follows the bones like the nearest spot of the model.
    points, tree = vertices(o), BVHTree.FromPolygons(skin.tolist(), figure.faces)
    weights = np.empty((len(points), len(figure.bones)))
    for i, p in enumerate(points):
        spot, _, face, _ = tree.find_nearest(p)
        face = figure.faces[face]
        weights[i] = np.array(poly_3d_calc([Vector(skin[k]) for k in face], spot)) @ figure.weights[face]
    bones = {k: (b[0], start[k], end[k]) for k, b in figure.bones.items()}
    return Figure(points, [list(f.vertices) for f in o.data.polygons], bones, weights / weights.sum(1, keepdims=True))


def add_toy(toy, pose, skin, seat=None, front=None):
    """The toy in a pose; what lies behind `front` rests on the seat."""
    start, end, turn = pose
    points, z = toy.skin(start, turn), toy.points[:, 2]
    if seat is not None:
        lies_flat(points, seat, (points[:, 0] < front) & (z > toy.bones['calf_l'][1][2]))
    o = add_mesh('toy', points, toy.faces)
    height = o.data.attributes.new('height', 'FLOAT', 'POINT')
    height.data.foreach_set('value', (z - z.min()) / (z.max() - z.min()))
    neck = toy.bones['neck_01'][1][2]
    soften(o, start, end, 12, np.clip((z - neck + 0.01) / 0.04, 0, 1))
    o.data.materials.append(skin)


def toy_material():
    """The colours stay with the body when it moves."""
    def height(nodes, _):
        attribute = nodes.new('ShaderNodeAttribute')
        attribute.attribute_name = 'height'
        return attribute.outputs['Fac']

    return skin_material(height)


def hand(toy, s, curl, palm=0):
    """Curls the fingers, in degrees at each joint. `palm` turns the palm from
    facing the body to facing down."""
    y = dict(SIDES)[s]
    _, head, tail = toy.bones[f'middle_01_{s}']
    axis = np.cross(tail - head, np.cross(toy.bones[f'pinky_01_{s}'][1] - toy.bones[f'index_01_{s}'][1], tail - head))
    if np.cross(axis, tail - head)[1] * y > 0:
        axis = -axis
    bend = {f'{f}_0{k}_{s}': spin(axis, curl) for f in FINGERS for k in (1, 2, 3)}
    bend |= {f'thumb_0{k}_{s}': spin(axis, curl / 4) for k in (1, 2, 3)}
    for bone in (f'lowerarm_{s}', f'hand_{s}'):
        _, head, tail = toy.bones[bone]
        bend[bone] = spin(tail - head, y * palm / 2)
    return bend


def track(keys, t, ends=(0, 0)):
    """A smooth line through (time, value) that never overshoots; `ends` are
    its slopes at both ends."""
    x, y = np.array(keys, float).T
    steps = np.diff(y) / np.diff(x)
    slopes = [ends[0], *(0 if a * b <= 0 else 2 / (1 / a + 1 / b) for a, b in zip(steps, steps[1:])), ends[1]]
    i = int(np.clip(np.searchsorted(x, t) - 1, 0, len(x) - 2))
    h = x[i + 1] - x[i]
    s = min(max((t - x[i]) / h, 0), 1)
    return ((2 * s**3 - 3 * s**2 + 1) * y[i] + (s**3 - 2 * s**2 + s) * h * slopes[i]
            + (3 * s**2 - 2 * s**3) * y[i + 1] + (s**3 - s**2) * h * slopes[i + 1])


# ---- Walking ---------------------------------------------------------------

STRIDE = 1.40  # metres in one step cycle, which is two steps
ON_GROUND = 0.60  # the share of the cycle a foot is on the ground
HEEL, BALL, TOES = -0.053, 0.121, 0.188  # along the foot, from the ankle
ANKLE = 0.069  # above the floor


def tipped(x, z, tilt):
    """A point of the foot when the heel is up by `tilt`."""
    return x * math.cos(tilt) + z * math.sin(tilt), z * math.cos(tilt) - x * math.sin(tilt)


def foot(q):
    """The ankle, forward of the hips and up from the floor; the tilt of the
    foot; the bend of its toes. At 0 of the cycle the heel lands."""
    q %= 1
    if q <= ON_GROUND:
        return planted(q)
    w = (q - ON_GROUND) / (1 - ON_GROUND)
    (x0, z0, *_), (x1, z1, *_) = planted(ON_GROUND), planted(0)
    x = track([(0, x0), (1, x1)], w, (-0.05, -0.08))
    z = track([(0, z0), (0.14, z0 + 0.05), (0.45, 0.178), (0.72, 0.088), (1, z1)], w, (0.24, -0.02))
    tilt = track([(0, 65), (0.10, 62), (0.50, 14), (0.74, -9), (1, -20)], w, (90, -15))
    return x, z, math.radians(tilt), math.radians(38) * max(0, 1 - w / 0.35) ** 2


def planted(q):
    """The same while the foot stays in its place on the ground: it rolls over
    the heel, stands flat, and rolls over the ball and the toes."""
    x = 0.329 - STRIDE * q
    tilt = math.radians(track([(0, -20), (0.08, 0), (0.33, 0), (0.45, 8), (0.53, 30), (0.60, 65)], q, (330, 330)))
    if tilt <= 0:
        dx, z = tipped(-HEEL, ANKLE, tilt)
        return x + HEEL + dx, z, tilt, 0
    toes = min(tilt, math.radians(38))
    dx, z = tipped(-BALL, ANKLE, tilt)
    tip, up = tipped(BALL - TOES, 0, tilt - toes)
    return x + TOES + tip + dx, up + z, tilt, toes


def walking(toy, p):
    """At `p` of the step cycle, which starts when the right heel lands. The
    knees bend as they do in people: about 20 degrees when the foot takes the
    weight, 40 when its toes leave, 60 in the swing, and nearly straight in
    between (table 3 of https://doi.org/10.1186/1471-2474-6-17)."""
    floor = toy.points[:, 2].min()
    sway = math.cos(2 * math.pi * p)
    drop = 3.5 * math.sin(2 * math.pi * (p + 0.05))
    hips = (0, -0.018 * math.cos(2 * math.pi * (p - 0.30)),
            floor + 0.8616 - 0.0185 * math.cos(4 * math.pi * (p - 0.02)))
    aim = {'spine_01': (0.05, 0, 1), 'spine_02': (0.06, 0, 1), 'spine_03': (0.05, 0, 1),
           'neck_01': (0.24, 0, 1), 'head': (0, 0, 1)}
    # The hips turn with the legs, the shoulders with the arms.
    bend = {'pelvis': spin((0, 0, 1), 6 * sway) @ spin((1, 0, 0), -drop)}
    for k in (1, 2, 3):
        bend[f'spine_0{k}'] = spin((0, 0, 1), -13 / 3 * sway) @ spin((1, 0, 0), drop / 3)
    for k in ('neck_01', 'head'):
        bend[k] = spin((0, 0, 1), 3.5 * sway)
    start, _, _ = toy.joints(aim, bend, hips)
    slope = math.atan2(ANKLE, BALL)
    for s, y in SIDES:
        q = p if s == 'r' else p + 0.5
        x, z, tilt, toes = foot(q)
        aim |= toy.reach(start, f'thigh_{s}', f'calf_{s}', (x, y * 0.062, floor + z), (1, y * 0.10, 0))
        aim[f'foot_{s}'] = (math.cos(slope + tilt), y * 0.10, -math.sin(slope + tilt))
        aim[f'ball_{s}'] = (math.cos(tilt - toes), y * 0.08, -math.sin(tilt - toes))
        swing = -math.cos(2 * math.pi * q)  # -1 back, 1 forward
        upper = math.radians(24 * swing - 1)
        lower = upper + math.radians(37 - 11 * math.cos(2 * math.pi * (q - 0.04)))
        aim[f'upperarm_{s}'] = (math.sin(upper), y * 0.13, -math.cos(upper))
        aim[f'lowerarm_{s}'] = (math.sin(lower), -y * (0.05 + 0.08 * max(0, swing)), -math.cos(lower))
        aim[f'hand_{s}'] = (math.sin(lower + 0.1), -y * 0.10, -math.cos(lower + 0.1))
        bend |= hand(toy, s, 28, palm=30)
    return toy.joints(aim, bend, hips)


# ---- Sitting down ----------------------------------------------------------

SEAT = 0.44  # above the floor

# From standing (0) over touching the seat (0.86) to sitting upright (1): the
# hip joints, forward of the ankles and up from the floor; the lean of the
# pelvis and of the back; the angle of the arms and how far they stretch.
SIT = [(0.00, 0.010, 0.888, 1, 1, 5, 0.475),
       (0.25, -0.090, 0.800, 23, 23, 40, 0.475),
       (0.50, -0.195, 0.675, 39, 39, 72, 0.472),
       (0.75, -0.290, 0.560, 42, 45, 82, 0.472),
       (0.86, -0.318, 0.523, 28, 40, 74, 0.462),
       (1.00, -0.322, 0.520, -14, 1, 29, 0.414)]


def sitting(toy, t):
    """The back stays straight, and until the seat is touched the body's
    weight stays above the feet."""
    floor = toy.points[:, 2].min()
    x, z, pelvis, back, arm, stretch = (track([(k[0], k[i]) for k in SIT], t) for i in range(1, 7))
    rest = max(0, (t - 0.86) / 0.14)
    aim, hips = {}, (x, 0, floor + z)
    bend = {'pelvis': spin((0, 1, 0), pelvis)}
    for k in (1, 2, 3):
        bend[f'spine_0{k}'] = spin((0, 1, 0), (back - pelvis) / 3)
    for k in ('neck_01', 'head'):
        bend[k] = spin((0, 1, 0), -0.36 * back)
    start, _, _ = toy.joints(aim, bend, hips)
    a, reached = math.radians(arm), min(1, arm / 60)
    aside = (0.05 - 0.07 * reached) * (1 - rest) - 0.04 * rest
    for s, y in SIDES:
        aim |= toy.reach(start, f'thigh_{s}', f'calf_{s}', (0, y * 0.115, floor + ANKLE), (1, y * 0.20, 0))
        aim |= {f'foot_{s}': (BALL, y * 0.018, -0.061), f'ball_{s}': (1, y * 0.12, 0)}
        wrist = start[f'upperarm_{s}'] + [math.sin(a) * stretch, y * aside, -math.cos(a) * stretch]
        aim |= toy.reach(start, f'upperarm_{s}', f'lowerarm_{s}', wrist, (-0.55, y * 0.45, -0.5))
        along = aim[f'lowerarm_{s}'] / np.linalg.norm(aim[f'lowerarm_{s}'])
        aim[f'hand_{s}'] = along * (1 - rest) + np.array([1, -y * 0.10, -0.12]) * rest
        bend |= hand(toy, s, 16 - 12 * reached, palm=45 * reached + 40 * rest)
    return toy.joints(aim, bend, hips)


# ---- The ball --------------------------------------------------------------

BALL_SIZE = 0.088  # its radius


def squeezing(toy, squeeze):
    """On the chair, the hands on the sides of the seat; from 0 to 1 the knees
    press the ball together. Also returns half the width of the ball."""
    floor, hips = toy.points[:, 2].min(), (0, 0, toy.points[:, 2].min() + SEAT + 0.08)
    half = BALL_SIZE - 0.026 * squeeze
    aim, bend = {}, {'pelvis': spin((0, 1, 0), -14)}
    for k in (1, 2, 3):
        bend[f'spine_0{k}'] = spin((0, 1, 0), 5)
    start, _, _ = toy.joints(aim, bend, hips)
    for s, y in SIDES:
        hip = start[f'thigh_{s}']
        thigh = np.array([0.392, y * (half + 0.055) - hip[1], -0.025])
        knee = hip + thigh / np.linalg.norm(thigh) * toy.length(f'thigh_{s}')
        aim |= {f'thigh_{s}': thigh, f'calf_{s}': [0.355, y * 0.135, floor + ANKLE] - knee,
                f'foot_{s}': (BALL, y * 0.012, -0.061), f'ball_{s}': (1, y * 0.08, 0)}
        wrist = (0.10, y * 0.262, floor + SEAT + 0.035)
        aim |= toy.reach(start, f'upperarm_{s}', f'lowerarm_{s}', wrist, (-0.6, y * 0.55, -0.2))
        aim[f'hand_{s}'] = (0.45, -y * 0.10, -0.9)
        bend |= hand(toy, s, 32, palm=20)
    return toy.joints(aim, bend, hips), half


def add_ball(pose, half, mat):
    """Pressed together it grows in the other directions."""
    x, _, z = (pose[0]['calf_l'] + pose[0]['calf_r']) / 2
    other = math.sqrt(BALL_SIZE**3 / half)

    def fill(bm):
        for p in bmesh.ops.create_uvsphere(bm, u_segments=64, v_segments=32, radius=1)['verts']:
            p.co = Vector((x - 0.005 + p.co.x * other, p.co.y * half, z + 0.035 + p.co.z * other))

    o = add_mesh('ball', [], [], mat)
    edit(o, fill)
    o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons))


# ---- The park --------------------------------------------------------------

SLAB = STRIDE / 2  # the length of a slab of the path
ROW = 10.6  # metres until the row of trees repeats

# Balls (forward, up, radius) that melt into a crown; how far back, how high
# the trunk is.
TREES = [(0.0, 0.0, 1.7, [(0, 2.5, 0.95), (0.55, 2.15, 0.7), (-0.6, 2.05, 0.72), (0.1, 3.2, 0.68)]),
         (3.7, 0.9, 1.2, [(0, 2.0, 0.62), (0, 2.6, 0.5), (0, 1.5, 0.56)]),
         (7.1, 0.2, 1.7, [(0, 2.4, 0.88), (0.6, 2.75, 0.76), (-0.5, 2.95, 0.72), (0.1, 3.3, 0.68)])]
BUSHES = [(1.85, -0.2, [(0, 0.35, 0.5), (0.5, 0.25, 0.38), (-0.45, 0.22, 0.34)]),
          (5.4, 0.4, [(0, 0.3, 0.42), (0.42, 0.3, 0.46)]),
          (8.9, 0.3, [(0, 0.32, 0.46), (0.5, 0.3, 0.4), (0.95, 0.2, 0.28)])]


def add_green(x, y, balls, mat):
    def fill(bm):
        for dx, z, radius in balls:
            for p in bmesh.ops.create_icosphere(bm, subdivisions=4, radius=radius)['verts']:
                p.co += Vector((x + dx, y, z))

    o = add_mesh('green', [], [])
    edit(o, fill)
    modify(o, 'REMESH', mode='VOXEL', voxel_size=0.06)
    modify(o, 'SMOOTH', factor=0.5, iterations=12)
    o.data.materials.append(mat)


def add_trees():
    leaves, wood = material('leaves', '#CFE6D6', 0.75), material('wood', '#DCD3CC', 0.75)
    for row in (-ROW, 0, ROW):
        for x, y, high, crown in TREES:
            add_rod((row + x, y, 0), (row + x, y, high), (0.11, 0.08), wood)
            add_green(row + x, y, crown, leaves)
        for x, y, balls in BUSHES:
            add_green(row + x, y, balls, leaves)


# ---- Rendering -------------------------------------------------------------


class View:
    """Seen `turn` degrees from the side and a little from above."""

    def __init__(self, turn):
        self.turn, self.up = math.radians(turn), math.radians(8)
        # Tilted by this, the camera sees the way to the front as level.
        self.tilt = math.atan(math.sin(self.up) * math.tan(self.turn))
        self.along = math.cos(self.turn) / math.cos(self.tilt)  # a metre of that way in the picture

    def add_camera(self, middle, size, level=False):
        """`size` is the longer side of the picture in metres."""
        t, u = self.turn, self.up
        away = np.array([math.sin(t) * math.cos(u), -math.cos(t) * math.cos(u), math.sin(u)])
        add_camera(np.array(middle) + away * 40, middle, size)
        if level:
            bpy.context.scene.camera.rotation_euler.rotate_axis('Z', -self.tilt)

    def add_lights(self, middle, floor, k=1):
        """`k` times as far away as for the figure."""
        t, spot = self.turn - 0.15, np.array([middle[0], middle[1], floor])
        add_light(spot + np.array([2.6 * math.sin(t) + 0.4, -2.6 * math.cos(t), 3.2]) * k, middle, 62 * k * k, 2.2 * k)
        add_light(spot + np.array([-2.4, -1.0, 1.6]) * k, middle, 18 * k * k, 2.0 * k, '#BFD4FF')


def film(folder, name, steps, add_moving):
    """Renders one frame for each step; `add_moving` puts in what moves."""
    still = set(bpy.data.objects)
    paths = []
    for k, step in enumerate(steps):
        for o in set(bpy.data.objects) - still:
            bpy.data.objects.remove(o)
        add_moving(step)
        paths.append(folder / f'{name}_{k}.png')
        render(paths[-1])
    return paths


def pack(paths, columns, out):
    frames = [with_soft_edges(p) for p in paths]
    w, h = frames[0].size
    sheet = Image.new('RGBA', (w * columns, h * math.ceil(len(frames) / columns)))
    for k, frame in enumerate(frames):
        sheet.paste(frame, (k % columns * w, k // columns * h))
    sheet.save(out, quality=84, method=6)


def spread(move, n):
    """`n` steps from 0 to 1. The app starts and ends the movement slowly; the
    steps are smaller there, so that two frames it mixes differ little."""
    fine = np.linspace(0, 1, 481)
    joints = [np.array(list(move(t)[0].values())) for t in fine]
    far = np.cumsum([0, *(np.linalg.norm(b - a, axis=1).max() for a, b in zip(joints, joints[1:]))])
    eased = fine * fine * (3 - 2 * fine)
    way = np.interp(np.linspace(0, 1, n), (fine + eased) / 2, eased)
    return np.interp(way * far[-1], far, fine)


def render_walk(toy, folder, out, draft):
    floor = toy.points[:, 2].min()
    view, middle = View(15), (0.02, 0, floor + 0.787)
    new_scene(330, 460, 8 if draft else 24)
    skin = toy_material()
    add_ground(floor)
    view.add_lights(middle, floor)
    view.add_camera(middle, 1.84, level=True)
    paths = film(folder, 'walk', np.arange(32) / 32, lambda p: add_toy(toy, walking(toy, p), skin))
    pack(paths, 8, out / 'walk.webp')

    # One slab of the path, as large as under the figure.
    new_scene(169, 85, 8 if draft else 64)
    slab = material('slab', '#FFFFFF', 0.7)
    for k in range(-6, 7):
        add_box((k * SLAB, 0, -0.03), (SLAB - 0.018, 1.0, 0.06), 0.012, slab)
    add_ground(-0.06)
    view.add_lights((0, 0, 0), 0)
    view.add_camera((0, 0, 0), SLAB * view.along, level=True)
    render(folder / 'path.png')
    with_soft_edges(folder / 'path.png', sides=False).save(out / 'path.webp', quality=88, method=6)

    # The trees are far away: small in the picture, and passing by slowly.
    new_scene(533, 240, 8 if draft else 64)
    add_trees()
    add_ground(0)
    middle = (0, 0, 1.85)
    view.add_lights(middle, 0, 6)
    view.add_camera(middle, ROW * view.along, level=True)
    render(folder / 'trees.png')
    with_soft_edges(folder / 'trees.png', sides=False).save(out / 'trees.webp', quality=88, method=6)


def render_sit(toy, folder, out, draft):
    floor = toy.points[:, 2].min()
    chair, seat = -0.32, floor + SEAT
    view, middle = View(18), (0.02, 0, floor + 0.80)
    new_scene(380, 470, 8 if draft else 24)
    skin = toy_material()
    add_ground(floor)
    add_chair(chair, floor, seat)
    view.add_lights(middle, floor)
    view.add_camera(middle, 1.88)
    steps = spread(lambda t: sitting(toy, t), 56)
    paths = film(folder, 'sit', steps, lambda t: add_toy(toy, sitting(toy, t), skin, seat, chair + 0.20))
    pack(paths, 8, out / 'sit.webp')


def render_ball(toy, folder, out, draft):
    floor = toy.points[:, 2].min()
    seat = floor + SEAT
    view, middle = View(50), (0.10, 0, floor + 0.61)
    new_scene(372, 490, 8 if draft else 24)
    skin, orange = toy_material(), material('ball', '#F0793F', 0.35)
    add_ground(floor)
    add_chair(0, floor, seat)
    view.add_lights(middle, floor)
    view.add_camera(middle, 1.45)

    def add_moving(squeeze):
        pose, half = squeezing(toy, squeeze)
        add_toy(toy, pose, skin, seat, 0.20)
        add_ball(pose, half, orange)

    pack(film(folder, 'ball', np.linspace(0, 1, 8), add_moving), 4, out / 'ball.webp')
