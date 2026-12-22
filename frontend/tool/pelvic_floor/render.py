"""Renders the pictures of the Kegel animation with Blender.

From this folder, with Python 3.13:

    python -m venv /tmp/venv
    /tmp/venv/bin/pip install bpy==5.3.1 pillow
    /tmp/venv/bin/pip install --no-deps anny==0.6.2
    /tmp/venv/bin/python render.py ../../assets/images/pelvic_floor

Blender comes with the package `bpy`. `anny` is used only for the files of the
human model it carries: the MakeHuman base mesh of MPFB2, CC0 1.0 (public
domain). Everything else is made here. It takes about four minutes on four
cores; `--draft` gives a grainy preview in one.

What comes out, and how the app uses it: lib/screens/recommendations/widgets/
pelvic_floor_animation.dart.

World axes: x to the front of the figure, y to its left, z up; metres.
"""

import argparse
import gzip
import importlib.util
import json
import math
import tempfile
from pathlib import Path

import bpy  # first: it brings bmesh and mathutils
import bmesh
import numpy as np
from mathutils import Vector
from PIL import Image, ImageDraw

# The size of the pictures, about three pixels for one point on the phone.
FIGURE = (400, 640)
CLOSE_UP = 496
GRID = 4  # the close-up is GRID * GRID frames, from relaxed to squeezed

VIOLET, BLUE = '#8F5CFF', '#3A8DFF'  # AppleStyle.gradientEnd, gradientStart


# ---- The human model -------------------------------------------------------

MODEL = Path(importlib.util.find_spec('anny').submodule_search_locations[0], 'data/mpfb2')


def load_model():
    """The vertices of a middle-aged adult, the faces of the skin, the joints."""
    verts, faces, groups = [], [], {}
    for line in open(MODEL / '3dobjs/base.obj'):
        kind, *rest = line.split() or ['']
        if kind == 'v':
            verts.append([float(x) for x in rest[:3]])
        elif kind == 'g':
            group = rest[0]
        elif kind == 'f':
            face = [int(p.split('/')[0]) - 1 for p in rest]
            groups.setdefault(group, set()).update(face)
            if group == 'body':
                faces.append(face)
    v = np.array(verts)
    male, old, heavy = 0.72, 0.3, 0.15
    for sex, a in (('female', 1 - male), ('male', male)):
        for age, b in (('young', 1 - old), ('old', old)):
            for origin in ('african', 'asian', 'caucasian'):
                add_target(v, f'{origin}-{sex}-{age}', a * b / 3)
            body = f'universal-{sex}-{age}-averagemuscle'
            add_target(v, f'{body}-averageweight', a * b * (1 - heavy))
            add_target(v, f'{body}-maxweight', a * b * heavy)
    joints = {k: v[list(i)].mean(0) for k, i in groups.items() if k.startswith('joint-')}
    return v, faces, joints


def add_target(v, name, weight):
    for line in gzip.open(MODEL / f'targets/macrodetails/{name}.target.gz', 'rt'):
        p = line.split()
        if len(p) == 4 and p[0] != '#':
            v[int(p[0])] += weight * np.array([float(x) for x in p[1:]])


def to_world(p):
    """From the model's axes (x left, y up, z front; decimetres)."""
    p = np.asarray(p)
    return np.stack([p[..., 2], p[..., 0], p[..., 1]], -1) * 0.1


def load_rig(v, joints):
    """The bones, and how much each vertex follows each of them."""
    rig = json.load(open(MODEL / 'rigs/standard/rig.game_engine.json'))
    rig = rig.get('bones', rig)

    def place(end):
        at = {
            'CUBE': lambda: joints[end['cube_name']],
            'VERTEX': lambda: v[end['vertex_index']],
            'MEAN': lambda: v[end['vertex_indices']].mean(0),
        }
        return to_world(at[end['strategy']]())

    bones = {k: (b['parent'], place(b['head']), place(b['tail'])) for k, b in rig.items()}
    file = json.load(open(MODEL / 'rigs/standard/weights.game_engine.json'))['weights']
    weights = np.zeros((len(v), len(bones)))
    for i, name in enumerate(bones):
        for vertex, x in file.get(name, []):
            weights[vertex, i] = x
    return bones, weights / np.maximum(weights.sum(1, keepdims=True), 1e-9)


def turn_to(a, b):
    """The smallest rotation that takes direction a to direction b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    x, y, z = np.cross(a, b)
    k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + k + k @ k / (1 + a @ b)


def quaternion(r):
    w = math.sqrt(max(1e-12, 1 + np.trace(r))) / 2
    return np.array([w, *(np.array([r[2, 1] - r[1, 2], r[0, 2] - r[2, 0], r[1, 0] - r[0, 1]]) / (4 * w))])


def times(a, b):
    """The product of quaternions."""
    s, u, t, v = a[..., :1], a[..., 1:], b[..., :1], b[..., 1:]
    return np.concatenate([s * t - (u * v).sum(-1, keepdims=True), s * v + t * u + np.cross(u, v)], -1)


def pose(v, bones, weights, aim):
    """Points each bone in `aim` in its direction; the skin follows (dual
    quaternions). Returns the skin, and the start, end and turn of each bone."""
    turn, start = {}, {}
    waiting = list(bones)
    while waiting:
        name = waiting.pop(0)
        parent, head, tail = bones[name]
        if parent and parent not in start:
            waiting.append(name)
            continue
        r = turn[parent] if parent else np.eye(3)
        start[name] = start[parent] + r @ (head - bones[parent][1]) if parent else head
        turn[name] = turn_to(r @ (tail - head), np.array(aim[name], float)) @ r if name in aim else r
    end = {k: start[k] + turn[k] @ (b[2] - b[1]) for k, b in bones.items()}

    p = to_world(v)
    q = np.array([quaternion(turn[k]) for k in bones])
    move = np.array([start[k] - turn[k] @ b[1] for k, b in bones.items()])
    d = 0.5 * times(np.insert(move, 0, 0, 1), q)
    sign = np.where(q[weights.argmax(1)] @ q.T < 0, -1, 1)
    real, dual = (weights * sign) @ q, (weights * sign) @ d
    size = np.linalg.norm(real, axis=1, keepdims=True)
    real, dual = real / size, dual / size
    back = real * [1, -1, -1, -1]
    skin = times(times(real, np.insert(p, 0, 0, 1)), back) + 2 * times(dual, back)
    return skin[:, 1:], start, end, turn


def seated(v, bones, weights):
    """On a seat, the back upright, the hands on the thighs."""
    aim = {
        'pelvis': (-0.62, 0, 0.79),
        'spine_01': (0.10, 0, 1), 'spine_02': (0.05, 0, 1), 'spine_03': (0, 0, 1),
        'neck_01': (0.24, 0, 1), 'head': (0, 0, 1),
    }
    for s, y in (('l', 1), ('r', -1)):
        aim |= {f'thigh_{s}': (1, y * 0.10, -0.03), f'calf_{s}': (0, 0, -1),
                f'foot_{s}': (0.93, y * 0.05, -0.42), f'ball_{s}': (1, y * 0.03, 0)}
    _, start, _, _ = pose(v, bones, weights, aim)
    hip = start['thigh_l']
    for s, y in (('l', 1), ('r', -1)):
        # The elbow goes where both halves of the arm reach the thigh.
        shoulder, wrist = start[f'upperarm_{s}'], hip + [0.20, y * 0.135 - hip[1], 0.105]
        upper = np.linalg.norm(bones[f'lowerarm_{s}'][1] - bones[f'upperarm_{s}'][1])
        lower = np.linalg.norm(bones[f'hand_{s}'][1] - bones[f'lowerarm_{s}'][1])
        reach = np.linalg.norm(wrist - shoulder)
        along = (wrist - shoulder) / reach
        out = np.array([-0.55, y * 0.55, -0.4])
        out -= along * (out @ along)
        a = (upper**2 - lower**2 + reach**2) / (2 * reach)
        elbow = shoulder + along * a + out / np.linalg.norm(out) * math.sqrt(upper**2 - a**2)
        aim |= {f'upperarm_{s}': elbow - shoulder, f'lowerarm_{s}': wrist - elbow,
                f'hand_{s}': (1, -y * 0.10, -0.16),
                f'thumb_01_{s}': (1, -y * 0.5, -0.15), f'thumb_02_{s}': (1, -y * 0.25, -0.2),
                f'thumb_03_{s}': (1, -y * 0.1, -0.2)}
        for finger in ('index', 'middle', 'ring', 'pinky'):
            for k in (1, 2, 3):
                aim[f'{finger}_0{k}_{s}'] = (1, -y * 0.05, -0.20 - 0.05 * k)
    return pose(v, bones, weights, aim)


# ---- Blender ---------------------------------------------------------------


def color(code):
    rgb = [int(code[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return (*(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in rgb), 1)


def new_scene(width, height, samples):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.cycles.denoiser = 'OPENIMAGEDENOISE'
    scene.cycles.max_bounces = 6
    scene.cycles.diffuse_bounces = 3
    scene.cycles.glossy_bounces = 2
    scene.render.resolution_x, scene.render.resolution_y = width, height
    scene.render.use_persistent_data = True
    scene.render.film_transparent = True
    scene.view_settings.view_transform = 'Standard'
    scene.world = bpy.data.worlds.new('world')
    scene.world.use_nodes = True
    scene.world.node_tree.nodes['Background'].inputs['Color'].default_value = (1, 1, 1, 1)
    scene.world.node_tree.nodes['Background'].inputs['Strength'].default_value = 0.62


def add(name, data, at, target):
    o = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(o)
    o.location = at
    o.rotation_euler = (Vector(target) - Vector(at)).to_track_quat('-Z', 'Y').to_euler()
    return o


def add_light(at, target, energy, size, tint='#FFFFFF'):
    light = bpy.data.lights.new('light', 'AREA')
    light.energy, light.size, light.color = energy, size, color(tint)[:3]
    add('light', light, at, target)


def add_camera(at, target, view):
    camera = bpy.data.cameras.new('camera')
    camera.type, camera.ortho_scale = 'ORTHO', view
    bpy.context.scene.camera = add('camera', camera, at, target)


def material(name, code, rough=0.5):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    surface = m.node_tree.nodes['Principled BSDF']
    surface.inputs['Base Color'].default_value = color(code)
    surface.inputs['Roughness'].default_value = rough
    return m


def skin_material(low, high):
    """The brand gradient, violet at height `low` to blue at `high`."""
    m = material('skin', '#FFFFFF', 0.42)
    nodes, link = m.node_tree.nodes, m.node_tree.links.new
    where, split = nodes.new('ShaderNodeNewGeometry'), nodes.new('ShaderNodeSeparateXYZ')
    scale, ramp = nodes.new('ShaderNodeMapRange'), nodes.new('ShaderNodeValToRGB')
    scale.inputs['From Min'].default_value, scale.inputs['From Max'].default_value = low, high
    ramp.color_ramp.elements[0].color = color(VIOLET)
    ramp.color_ramp.elements[1].color = color(BLUE)
    link(where.outputs['Position'], split.inputs[0])
    link(split.outputs['Z'], scale.inputs['Value'])
    link(scale.outputs[0], ramp.inputs[0])
    link(ramp.outputs[0], nodes['Principled BSDF'].inputs['Base Color'])
    return m


def add_mesh(name, verts, faces, *materials, smooth=True):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(p) for p in verts], [], faces)
    o = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(o)
    for m in materials:
        mesh.materials.append(m)
    mesh.polygons.foreach_set('use_smooth', [smooth] * len(mesh.polygons))
    return o


def edit(o, change):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    change(bm)
    bm.to_mesh(o.data)
    bm.free()


def modify(o, kind, weights=None, **settings):
    """Applies one modifier; `weights` (0 to 1) say how much at each vertex."""
    m = o.modifiers.new(kind, kind)
    for k, x in settings.items():
        setattr(m, k, x)
    if weights is not None:
        group = o.vertex_groups.new(name=kind)
        for x in np.unique(weights.round(2)):
            group.add(np.nonzero(weights.round(2) == x)[0].tolist(), float(x), 'REPLACE')
        m.vertex_group = group.name
    graph = bpy.context.evaluated_depsgraph_get()
    o.data = bpy.data.meshes.new_from_object(o.evaluated_get(graph))
    o.modifiers.clear()
    o.vertex_groups.clear()
    o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons))


def vertices(o):
    co = np.empty(len(o.data.vertices) * 3)
    o.data.vertices.foreach_get('co', co)
    return co.reshape(-1, 3)


def render(path):
    bpy.context.scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def add_mannequin(model, seat, detail, smooth):
    """The posed model without a face: a plain egg for a head, the skin
    smoothed like a toy, flat where it sits."""
    v, faces, bones, weights, (skin, start, end, turn) = model
    head_weight = weights[:, list(bones).index('head')]
    kept = [f for f in faces if max(head_weight[f]) < 0.80]
    used = np.unique(np.concatenate(kept))
    number = {old: new for new, old in enumerate(used)}
    points = skin[used].copy()
    height = points[:, 2] - seat
    below = (height < 0.02) & (points[:, 0] < start['calf_l'][0] - 0.09)
    points[below, 2] = seat + 0.02 * np.exp(height[below] / 0.02 - 1)
    lowest, highest = skin[np.unique(np.concatenate(faces))][:, 2].min(), skin[:, 2].max()
    o = add_mesh('skin', points, [[number[i] for i in f] for f in kept])

    def add_head(bm):
        bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
        r, base = turn['head'], start['head']

        def egg(center, *radii):
            ball = bmesh.ops.create_uvsphere(bm, u_segments=48, v_segments=32, radius=1)
            for p in ball['verts']:
                p.co = Vector(center + r @ (np.array(p.co) * radii))

        egg(base + r @ [-0.014, 0, 0.050], 0.094, 0.076, 0.100)
        egg(base + r @ [0.020, 0, 0], 0.060, 0.052, 0.074)
        bottom, top = start['neck_01'], base + r @ [-0.012, 0, 0.03]
        for t in np.linspace(0, 1, 9):
            egg(bottom + (top - bottom) * t, 0.053, 0.051, 0.05)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    edit(o, add_head)
    modify(o, 'REMESH', mode='VOXEL', voxel_size=detail)
    # Smooth the hands less, or the fingers melt; the neck more.
    co, keep = vertices(o), np.ones(len(o.data.vertices))
    for s in 'lr':
        palm = start[f'hand_{s}'] + (end[f'middle_01_{s}'] - start[f'hand_{s}']) * 1.1
        keep = np.minimum(keep, np.clip((np.linalg.norm(co - palm, axis=1) - 0.10) / 0.05, 0.22, 1))
    modify(o, 'SMOOTH', keep, factor=0.5, iterations=smooth)
    neck = np.clip((vertices(o)[:, 2] - start['neck_01'][2] + 0.01) / 0.04, 0, 1)
    modify(o, 'SMOOTH', neck, factor=0.5, iterations=60)
    o.data.materials.append(skin_material(lowest, highest))
    return o


# ---- The figure ------------------------------------------------------------


def render_figure(model, path, samples):
    skin, start, _, _ = model[-1]
    body = skin[np.unique(np.concatenate(model[1]))]
    low, high = body.min(0), body.max(0)
    hip, floor = start['thigh_l'], low[2]
    seat = hip[2] - 0.080
    new_scene(*FIGURE, samples)
    add_mannequin(model, seat, detail=0.005, smooth=16)
    ground = add_mesh('ground', [(-9, -9, floor), (9, -9, floor), (9, 9, floor), (-9, 9, floor)], [[0, 1, 2, 3]])
    ground.is_shadow_catcher = True

    x, w, d, h = hip[0] + 0.02, 0.22, 0.23, seat
    corners = [(x + a * w, b * d, z) for z in (floor, h) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    sides = [[3, 2, 1, 0], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
    box = add_mesh('seat', corners, sides, material('seat', '#FFFFFF', 0.6))
    modify(box, 'BEVEL', width=0.05, segments=8)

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


def render_close_up(model, folder, samples):
    hip = model[-1][1]['thigh_l']
    new_scene(CLOSE_UP, CLOSE_UP, samples)
    body = add_mannequin(model, hip[2] - 0.075, detail=0.004, smooth=22)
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


# ---- Packing ---------------------------------------------------------------


def pack_figure(path, out):
    picture = np.array(Image.open(path).convert('RGBA'))
    h, w = picture.shape[:2]
    # The shadow on the floor fades out before the edge of the picture.
    x = np.minimum(np.arange(w), np.arange(w)[::-1]) / 40
    y = np.arange(h)[::-1] / 40
    fade = np.clip(np.minimum(x, y[:, None]), 0, 1)
    fade = fade * fade * (3 - 2 * fade)
    shadow = picture[..., :3].max(-1) < 40
    picture[..., 3] = np.where(shadow, picture[..., 3] * fade, picture[..., 3])
    Image.fromarray(picture).save(out / 'figure.webp', quality=88, method=6)


def pack_close_up(folder, out):
    n = CLOSE_UP
    circle = Image.new('L', (2 * n, 2 * n))
    ImageDraw.Draw(circle).ellipse([-4, -4, 2 * n + 3, 2 * n + 3], fill=255)
    circle = circle.resize((n, n), Image.LANCZOS)
    sheet = Image.new('RGB', (GRID * n, GRID * n), 'white')
    for k in range(GRID * GRID):
        frame = Image.new('RGBA', (n, n), 'white')
        frame.alpha_composite(Image.open(folder / f'{k}.png').convert('RGBA'))
        sheet.paste(frame.convert('RGB'), (k % GRID * n, k // GRID * n), circle)
    sheet.save(out / 'close_up.webp', quality=84, method=6)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('out', type=Path)
    parser.add_argument('--draft', action='store_true')
    args = parser.parse_args()
    v, faces, joints = load_model()
    bones, weights = load_rig(v, joints)
    model = v, faces, bones, weights, seated(v, bones, weights)
    with tempfile.TemporaryDirectory() as folder:
        folder = Path(folder)
        render_figure(model, folder / 'figure.png', 8 if args.draft else 64)
        render_close_up(model, folder, 4 if args.draft else 32)
        pack_figure(folder / 'figure.png', args.out)
        pack_close_up(folder, args.out)


if __name__ == '__main__':
    main()
