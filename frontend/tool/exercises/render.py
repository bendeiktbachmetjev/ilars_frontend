"""Renders the pictures of the exercise animations with Blender.

From this folder, with Python 3.13:

    python -m venv /tmp/venv
    /tmp/venv/bin/pip install bpy==5.3.1 pillow
    /tmp/venv/bin/pip install --no-deps anny==0.6.2
    /tmp/venv/bin/python render.py ../../assets/images/exercises

Blender comes with the package `bpy`; no graphics card is needed. It takes
about twenty minutes on four cores. Add walk, sit, ball or kegel to render
only these; `--draft` gives a grainy preview.
"""

import argparse
import tempfile
from pathlib import Path

from kegel import render_kegel
from mannequin import load_figure
from movements import make_toy, render_ball, render_sit, render_walk


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('out', type=Path)
    parser.add_argument('names', nargs='*', default=['walk', 'sit', 'ball', 'kegel'])
    parser.add_argument('--draft', action='store_true')
    args = parser.parse_args()
    figure = load_figure()
    toy = make_toy(figure)
    render = {
        'walk': (render_walk, toy), 'sit': (render_sit, toy), 'ball': (render_ball, toy),
        'kegel': (render_kegel, figure),
    }
    with tempfile.TemporaryDirectory() as folder:
        for name in args.names:
            draw, who = render[name]
            draw(who, Path(folder), args.out, args.draft)


if __name__ == '__main__':
    main()
