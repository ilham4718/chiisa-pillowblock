# encoding: UTF-8
"""Ganti blok plate_mesh di builder.rb dengan versi kaki + blok tengah."""
import io
import os
import re

SRC = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                   'chiisa_pillowblock', 'builder.rb')

NEW = '''      # Kaki (foot): kotak dengan slot stadium + dua sudut luar rounded R5.
      # sgn = +1 kaki +Y, -1 kaki -Y (dicerminkan).
      def foot_mesh(p, sgn)
        v, f = foot_mesh_plus(p)
        return [v, f] if sgn > 0
        vm = v.map { |x, y, z| [x, -y, z] }
        [vm, Geom.outward(vm, f)]
      end

      def foot_mesh_plus(p)
        a = p[:a] / 2.0
        hl = p[:l] / 2.0
        h1 = p[:h1]
        yp = p[:y_pad]
        nw = p[:n] / 2.0
        nl = p[:n1] / 2.0
        jc = p[:j] / 2.0
        cr = p[:corner_r]
        seg = 8

        verts = []
        vmap = {}
        add = lambda do |x, y, z|
          key = [x.round(5), y.round(5), z.round(5)]
          i = vmap[key]
          return i if i
          verts << [x, y, z]
          vmap[key] = verts.length - 1
        end
        polys = []

        face = lambda do |pts, z, up|
          idx = pts.map { |q| add.call(q[0], q[1], z) }
          ar = 0.0
          pts.each_with_index do |q, i|
            q2 = pts[(i + 1) % pts.length]
            ar += q[0] * q2[1] - q2[0] * q[1]
          end
          idx = idx.reverse if (up && ar < 0.0) || (!up && ar > 0.0)
          polys << idx
        end

        wall = lambda do |q0, q1, z0, z1, ox, oy|
          i0 = add.call(q0[0], q0[1], z0)
          i1 = add.call(q1[0], q1[1], z0)
          i2 = add.call(q1[0], q1[1], z1)
          i3 = add.call(q0[0], q0[1], z1)
          nx = (q1[1] - q0[1]) * (z1 - z0)
          ny = -(q1[0] - q0[0]) * (z1 - z0)
          polys << if nx * ox + ny * oy < 0.0
                     [i3, i2, i1, i0]
                   else
                     [i0, i1, i2, i3]
                   end
        end

        xs = [-a, -a + cr, -nw, 0.0, nw, a - cr, a]
        yb = [yp]
        yb.concat([jc - nl, jc - nl + nw, jc + nl - nw, jc + nl])
        yb.concat([hl - cr, hl])
        yb = yb.uniq.sort
        rows = yb.length - 1

        kind = Array.new(rows)
        cy = Array.new(rows)
        rows.times do |r|
          y0 = yb[r]
          y1 = yb[r + 1]
          next unless y0 >= jc - nl - 1e-6 && y1 <= jc + nl + 1e-6
          if (y0 - (jc - nl)).abs < 1e-6
            kind[r] = :lowcap
            cy[r] = jc - nl + nw
          elsif (y1 - (jc + nl)).abs < 1e-6
            kind[r] = :highcap
            cy[r] = jc + nl - nw
          else
            kind[r] = :straight
          end
        end

        cap = lambda do |c, corner_pt, ang0, ang1, z, up|
          (0...seg).each do |k|
            a0 = ang0 + (ang1 - ang0) * k / seg
            a1 = ang0 + (ang1 - ang0) * (k + 1) / seg
            p0 = [c[0] + nw * Math.cos(a0), c[1] + nw * Math.sin(a0)]
            p1 = [c[0] + nw * Math.cos(a1), c[1] + nw * Math.sin(a1)]
            face.call([corner_pt, p0, p1], z, up)
            if up
              wall.call(p0, p1, 0.0, h1, c[0] - p0[0], c[1] - p0[1])
            end
          end
        end

        corner = lambda do |c, ang0, ang1, z, up|
          (0...seg).each do |k|
            a0 = ang0 + (ang1 - ang0) * k / seg
            a1 = ang0 + (ang1 - ang0) * (k + 1) / seg
            p0 = [c[0] + cr * Math.cos(a0), c[1] + cr * Math.sin(a0)]
            p1 = [c[0] + cr * Math.cos(a1), c[1] + cr * Math.sin(a1)]
            face.call([[c[0], c[1]], p0, p1], z, up)
            if up
              wall.call(p0, p1, 0.0, h1, p0[0] - c[0], p0[1] - c[1])
            end
          end
        end

        [true, false].each do |up|
          z = up ? h1 : 0.0
          rows.times do |r|
            y0 = yb[r]
            y1 = yb[r + 1]
            6.times do |ci|
              x0 = xs[ci]
              x1 = xs[ci + 1]
              if ci == 2 || ci == 3
                next if kind[r] == :straight || kind[r] == :lowcap ||
                        kind[r] == :highcap
              end
              next if (ci == 0 || ci == 5) && r == rows - 1
              face.call([[x0, y0], [x1, y0], [x1, y1], [x0, y1]], z, up)
            end
            if kind[r] == :lowcap
              c = [0.0, cy[r]]
              cap.call(c, [-nw, y0], 270.0 * Math::PI / 180.0,
                       180.0 * Math::PI / 180.0, z, up)
              cap.call(c, [nw, y0], 0.0, -90.0 * Math::PI / 180.0, z, up)
            elsif kind[r] == :highcap
              c = [0.0, cy[r]]
              cap.call(c, [-nw, y1], 180.0 * Math::PI / 180.0,
                       90.0 * Math::PI / 180.0, z, up)
              cap.call(c, [nw, y1], 90.0 * Math::PI / 180.0, 0.0, z, up)
            end
          end
          corner.call([-a + cr, hl - cr], 180.0 * Math::PI / 180.0,
                      90.0 * Math::PI / 180.0, z, up)
          corner.call([a - cr, hl - cr], 90.0 * Math::PI / 180.0,
                      0.0, z, up)
        end

        rows.times do |r|
          next if r == rows - 1
          wall.call([a, yb[r]], [a, yb[r + 1]], 0.0, h1, 1.0, 0.0)
          wall.call([-a, yb[r]], [-a, yb[r + 1]], 0.0, h1, -1.0, 0.0)
        end
        (1..4).each do |ci|
          wall.call([xs[ci], hl], [xs[ci + 1], hl], 0.0, h1, 0.0, 1.0)
        end
        (0..5).each do |ci|
          wall.call([xs[ci], yp], [xs[ci + 1], yp], 0.0, h1, 0.0, -1.0)
        end
        rows.times do |r|
          next unless kind[r] == :straight
          wall.call([nw, yb[r]], [nw, yb[r + 1]], 0.0, h1, -1.0, 0.0)
          wall.call([-nw, yb[r]], [-nw, yb[r + 1]], 0.0, h1, 1.0, 0.0)
        end

        [verts, Geom.outward(verts, polys)]
      end

      # Alas = dua kaki + blok tengah (lebih sempit, sejajar rumah bearing).
      def plate_mesh(p)
        parts = []
        parts << foot_mesh(p, 1)
        parts << foot_mesh(p, -1)
        parts << Geom.box(0.0, 0.0, p[:h_mid] / 2.0, p[:depth],
                          2.0 * (p[:y_pad] + 0.5), p[:h_mid])
        Geom.merge(parts)
      end

'''


def main():
    with io.open(SRC, encoding='utf-8') as fh:
        src = fh.read()
    start = src.index('      # Alas: satu mesh rata')
    end = src.index('      def bearing_outer_mesh')
    out = src[:start] + NEW + src[end:]
    with io.open(SRC, 'w', encoding='utf-8', newline='') as fh:
        fh.write(out)
    print('ganti plate_mesh: %d -> %d karakter' % (len(src), len(out)))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
