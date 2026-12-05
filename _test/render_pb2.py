# encoding: UTF-8
"""Render tampak depan besar + potongan dekat bearing."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(HERE)),
                                'chiisa_checkvalve_src', '_test'))
import render_zbuf as Z  # noqa: E402

COLORS = {
    'base': (0x8F, 0x91, 0x94), 'dome': (0x8F, 0x91, 0x94),
    'nipple': (0xB0, 0x8D, 0x57), 'bearing_outer': (0xA9, 0xAE, 0xB3),
    'bearing_inner': (0xC9, 0xCD, 0xD1), 'bearing_seal': (0x2A, 0x2A, 0x2A),
    'screw': (0x3A, 0x3A, 0x3A), 'shaft': (0xD9, 0xD9, 0xD9),
}

num = sys.argv[1] if len(sys.argv) > 1 else '205'
path = os.path.join(HERE, 'out', 'ucp%s.obj' % num)
im = Z.render_zbuf(path, yaw=90, pitch=0, W=760, H=700, ss=2,
                   label='UCP%s tampak depan' % num, palette=COLORS)
im.save(os.path.join(HERE, 'out', 'ucp%s_front.png' % num))
im2 = Z.render_zbuf(path, yaw=62, pitch=30, W=760, H=700, ss=2,
                    label='UCP%s iso' % num, palette=COLORS)
im2.save(os.path.join(HERE, 'out', 'ucp%s_iso.png' % num))
print('ok')
