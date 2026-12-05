# encoding: UTF-8
"""Render pratinjau OBJ pillow block: tampak depan, iso, samping."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
CV = os.path.join(os.path.dirname(os.path.dirname(HERE)),
                  'chiisa_checkvalve_src', '_test')
sys.path.insert(0, CV)

import render_zbuf as Z  # noqa: E402

COLORS = {
    'base': (0x8F, 0x91, 0x94), 'dome': (0x8F, 0x91, 0x94),
    'nipple': (0xB0, 0x8D, 0x57), 'bearing_outer': (0xA9, 0xAE, 0xB3),
    'bearing_inner': (0xC9, 0xCD, 0xD1), 'bearing_seal': (0x2A, 0x2A, 0x2A),
    'screw': (0x3A, 0x3A, 0x3A), 'shaft': (0xD9, 0xD9, 0xD9),
}

num = sys.argv[1] if len(sys.argv) > 1 else '205'
path = os.path.join(HERE, 'out', 'ucp%s.obj' % num)
views = [('front', 0, 6), ('iso', 38, 22), ('side', 90, 8)]
imgs = []
for name, yaw, pitch in views:
    im = Z.render_zbuf(path, yaw=yaw, pitch=pitch, W=300, H=340, ss=2,
                       label='UCP%s %s' % (num, name), palette=COLORS)
    im.save(os.path.join(HERE, 'out', 'ucp%s_%s.png' % (num, name)))
    imgs.append(im)

sheet = Z.Image.new('RGB', (300 * len(imgs), 340), (250, 249, 247))
for i, im in enumerate(imgs):
    sheet.paste(im, (300 * i, 0))
sheet.save(os.path.join(HERE, 'out', 'ucp%s_sheet.png' % num))
print('ok ucp%s' % num)
