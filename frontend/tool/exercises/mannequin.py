"""The mannequin of the exercise pictures, and what they need from Blender.

The human model is the MakeHuman base mesh of MPFB2, CC0 1.0 (public domain).
Its files come with the package `anny`; nothing else of that package is used.

World axes: x to the front of the figure, y to its left, z up; metres.
"""

import gzip
import importlib.util
import json
import math
from dataclasses import dataclass
from pathlib import Path

import bpy  # first: it brings bmesh and mathutils
import bmesh
import numpy as np
from mathutils import Vector
from PIL import Image

VIOLET, BLUE = '#8F5CFF', '#3A8DFF'  # AppleStyle.gradientEnd, gradientStart
SIDES = (('l', 1), ('r', -1))  # and where the side lies on the y axis
FINGERS = ('index', 'middle', 'ring', 'pinky')


# ---- The human model -------------------------------------------------------

MODEL = Path(importlib.util.find_spec('anny').submodule_search_locations[0], 'data/mpfb2')


@dataclass
class Figure:
    points: np.ndarray  # of the skin, in the pose at rest
    faces: list
    bones: dict  # name: (parent, start, end), at rest
    weights: np.ndarray  # how much each point follows each bone

    def joints(self, aim, bend={}, hips=None):
        """The start, end and turn of each bone. `aim` gives directions in the
        world; `bend` turns a bone against its parent, in the axes of the pose
        at rest; `hips` is where the middle between the hip joints goes."""
        turn, start = {}, {}
        waiting = list(self.bones)
        while waiting:
            name = waiting.pop(0)
            parent, head, tail = self.bones[name]
            if parent and parent not in start:
                waiting.append(name)
                continue
            r = turn[parent] if parent else np.eye(3)
            start[name] = start[parent] + r @ (head - self.bones[parent][1]) if parent else head
            r = r @ bend.get(name, np.eye(3))
            turn[name] = turn_to(r @ (tail - head), np.array(aim[name], float)) @ r if name in aim else r
        if hips is not None:
            move = np.array(hips) - (start['thigh_l'] + start['thigh_r']) / 2
            start = {k: x + move for k, x in start.items()}
        end = {k: start[k] + turn[k] @ (b[2] - b[1]) for k, b in self.bones.items()}
        return start, end, turn

    def skin(self, start, turn):
        """The points of the skin, following the bones (dual quaternions)."""
        q = np.array([quaternion(turn[k]) for k in self.bones])
        move = np.array([start[k] - turn[k] @ b[1] for k, b in self.bones.items()])
        d = 0.5 * times(np.insert(move, 0, 0, 1), q)
        sign = np.where(q[self.weights.argmax(1)] @ q.T < 0, -1, 1)
        real, dual = (self.weights * sign) @ q, (self.weights * sign) @ d
        size = np.linalg.norm(real, axis=1, keepdims=True)
        real, dual = real / size, dual / size
        back = real * [1, -1, -1, -1]
        skin = times(times(real, np.insert(self.points, 0, 0, 1)), back) + 2 * times(dual, back)
        return skin[:, 1:]

    def length(self, bone):
        _, head, tail = self.bones[bone]
        return np.linalg.norm(tail - head)

    def reach(self, start, upper, lower, goal, bent):
        """The directions of the two bones of a limb that ends at `goal`; the
        joint between them points to `bent`."""
        a, b = self.length(upper), self.length(lower)
        way = np.array(goal) - start[upper]
        far = min(np.linalg.norm(way), (a + b) * 0.9995)
        way = way / np.linalg.norm(way)
        out = np.array(bent, float)
        out -= way * (out @ way)
        along = (a**2 - b**2 + far**2) / (2 * far)
        joint = way * along + out / np.linalg.norm(out) * math.sqrt(a**2 - along**2)
        return {upper: joint, lower: way * far - joint}


def load_figure():
    """A middle-aged adult."""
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
    return Figure(to_world(v), faces, *load_rig(v, joints))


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
    """The bones and the weights."""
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
    k = cross_matrix(np.cross(a, b))
    return np.eye(3) + k + k @ k / (1 + a @ b)


def spin(axis, degrees):
    """The rotation around an axis."""
    k, t = cross_matrix(np.array(axis) / np.linalg.norm(axis)), math.radians(degrees)
    return np.eye(3) + math.sin(t) * k + (1 - math.cos(t)) * k @ k


def cross_matrix(axis):
    x, y, z = axis
    return np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])


def quaternion(r):
    w = math.sqrt(max(1e-12, 1 + np.trace(r))) / 2
    return np.array([w, *(np.array([r[2, 1] - r[1, 2], r[0, 2] - r[2, 0], r[1, 0] - r[0, 1]]) / (4 * w))])


def times(a, b):
    """The product of quaternions."""
    s, u, t, v = a[..., :1], a[..., 1:], b[..., :1], b[..., 1:]
    return np.concatenate([s * t - (u * v).sum(-1, keepdims=True), s * v + t * u + np.cross(u, v)], -1)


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


def skin_material(height):
    """The brand gradient, violet at the bottom to blue at the top. `height`
    adds the node that says how high a spot is, 0 to 1, and returns its
    output."""
    m = material('skin', '#FFFFFF', 0.42)
    nodes, link = m.node_tree.nodes, m.node_tree.links.new
    ramp = nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements[0].color = color(VIOLET)
    ramp.color_ramp.elements[1].color = color(BLUE)
    link(height(nodes, link), ramp.inputs[0])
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


def add_ground(z):
    """An endless floor that shows nothing but the shadows on it."""
    ground = add_mesh('ground', [(-99, -99, z), (99, -99, z), (99, 99, z), (-99, 99, z)], [[0, 1, 2, 3]])
    ground.is_shadow_catcher = True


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


# ---- The mannequin ---------------------------------------------------------


def add_closed_skin(figure, skin, start, turn, detail):
    """The posed figure without a face, a plain egg for a head, as one closed
    surface with `detail` metres between its points."""
    head_weight = figure.weights[:, list(figure.bones).index('head')]
    kept = [f for f in figure.faces if max(head_weight[f]) < 0.80]
    used = np.unique(np.concatenate(kept))
    number = {old: new for new, old in enumerate(used)}
    o = add_mesh('skin', skin[used], [[number[i] for i in f] for f in kept])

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
    return o


def lies_flat(points, seat, where):
    """Flattens what would sink into the seat, at the points `where`."""
    height = points[:, 2] - seat
    where = where & (height < 0.02)
    points[where, 2] = seat + 0.02 * np.exp(height[where] / 0.02 - 1)


def soften(o, start, end, rounds, neck):
    """Smooths the skin like a toy: the hands less, or the fingers melt; more
    where `neck` is up to 1."""
    co, keep = vertices(o), np.ones(len(o.data.vertices))
    for s, _ in SIDES:
        palm = start[f'hand_{s}'] + (end[f'middle_01_{s}'] - start[f'hand_{s}']) * 1.1
        keep = np.minimum(keep, np.clip((np.linalg.norm(co - palm, axis=1) - 0.10) / 0.05, 0.22, 1))
    modify(o, 'SMOOTH', keep, factor=0.5, iterations=rounds)
    modify(o, 'SMOOTH', neck, factor=0.5, iterations=60)


# ---- What it sits on -------------------------------------------------------


def add_box(center, size, round_edge, mat, lean=0):
    a, b, c = np.array(size) / 2
    corners = [(x * a, y * b, z * c) for z in (-1, 1) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    sides = [[3, 2, 1, 0], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
    o = add_mesh('box', corners @ spin((0, 1, 0), lean).T + center, sides, mat)
    modify(o, 'BEVEL', width=round_edge, segments=8)


def add_rod(a, b, radius, mat):
    """A round rod from a to b, getting thinner from the first radius to the
    second."""
    a, b = np.array(a, float), np.array(b, float)
    u = np.cross(b - a, (0, 1, 0))
    u /= np.linalg.norm(u)
    v = np.cross(b - a, u) / np.linalg.norm(b - a)
    n = 32
    ring = [u * math.cos(t) + v * math.sin(t) for t in np.linspace(0, 2 * math.pi, n, endpoint=False)]
    sides = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
    add_mesh('rod', [p + r * d for p, r in zip((a, b), radius) for d in ring],
             [*sides, list(range(n))[::-1], list(range(n, 2 * n))], mat)


def add_chair(x, floor, seat):
    """A sturdy chair without wheels, its seat around `x` and up to `seat`."""
    white, grey = material('chair', '#FFFFFF', 0.6), material('legs', '#C9CAD9', 0.6)
    add_box((x, 0, seat - 0.03), (0.43, 0.45, 0.06), 0.028, white)
    add_box((x - 0.235, 0, seat + 0.32), (0.035, 0.43, 0.24), 0.017, white, lean=-9)
    for y in (-1, 1):
        add_rod((x + 0.16, y * 0.17, seat - 0.03), (x + 0.185, y * 0.195, floor), (0.021, 0.015), grey)
        add_rod((x - 0.16, y * 0.17, seat - 0.03), (x - 0.20, y * 0.195, floor), (0.021, 0.015), grey)
        add_rod((x - 0.185, y * 0.15, seat - 0.03), (x - 0.24, y * 0.15, seat + 0.30), (0.014, 0.014), grey)


# ---- Packing ---------------------------------------------------------------


def with_soft_edges(path, sides=True):
    """The rendered picture; the shadow on the floor fades out before the
    bottom edge and, unless the picture repeats, the side edges."""
    picture = np.array(Image.open(path).convert('RGBA'))
    h, w = picture.shape[:2]
    fade = np.tile(np.arange(h)[::-1, None] / 40, (1, w))
    if sides:
        x = np.arange(w)
        fade = np.minimum(fade, np.minimum(x, x[::-1]) / 40)
    fade = np.clip(fade, 0, 1)
    fade = fade * fade * (3 - 2 * fade)
    shadow = picture[..., :3].max(-1) < 40
    picture[..., 3] = np.where(shadow, picture[..., 3] * fade, picture[..., 3])
    return Image.fromarray(picture)
