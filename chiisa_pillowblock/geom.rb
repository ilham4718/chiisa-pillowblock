# encoding: UTF-8
# Primitif mesh murni (tanpa API SketchUp), supaya bisa diuji headless.
# Semua koordinat dalam milimeter.

module Chiisa
  module PillowBlock
    module Geom
      module_function

      TAU = 2.0 * Math::PI

      def tet(a, b, c)
        (a[0] * (b[1] * c[2] - b[2] * c[1]) -
         a[1] * (b[0] * c[2] - b[2] * c[0]) +
         a[2] * (b[0] * c[1] - b[1] * c[0])) / 6.0
      end

      def volume(verts, polys)
        v = 0.0
        polys.each do |fc|
          (1...(fc.length - 1)).each do |k|
            v += tet(verts[fc[0]], verts[fc[k]], verts[fc[k + 1]])
          end
        end
        v
      end

      # Balik semua face kalau volume negatif, supaya normal menghadap keluar.
      def outward(verts, polys)
        volume(verts, polys) < 0.0 ? polys.map { |fc| fc.reverse } : polys
      end

      def point(t, r, th, axis)
        c = Math.cos(th)
        s = Math.sin(th)
        case axis
        when :z then [r * c, r * s, t]
        when :y then [r * c, t, r * s]
        else [t, r * c, r * s]
        end
      end

      # Profil [r, t] tertutup, diputar mengelilingi sumbu.
      def revolve(profile, seg, axis = :x)
        prof = profile.map { |q| [q[0].to_f, q[1].to_f] }
        n = prof.length
        verts = []
        prof.each do |r, t|
          seg.times { |j| verts << point(t, r, TAU * j / seg, axis) }
        end
        polys = []
        n.times do |i|
          i2 = (i + 1) % n
          seg.times do |j|
            j2 = (j + 1) % seg
            polys << [i * seg + j, i2 * seg + j, i2 * seg + j2, i * seg + j2]
          end
        end
        [verts, outward(verts, polys)]
      end

      def cylinder(r, a0, a1, seg, axis = :z, center = [0.0, 0.0, 0.0])
        return [[], []] if r <= 0.0
        verts = [point(a0, 0.0, 0.0, axis)]
        seg.times { |j| verts << point(a0, r, TAU * j / seg, axis) }
        verts << point(a1, 0.0, 0.0, axis)
        seg.times { |j| verts << point(a1, r, TAU * j / seg, axis) }
        cb = 0
        ct = 1 + seg
        verts_idx = lambda { |j| 1 + (j % seg) }
        verts_top = lambda { |j| 1 + seg + 1 + (j % seg) }
        polys = []
        seg.times do |j|
          j2 = (j + 1) % seg
          polys << [cb, verts_idx.call(j2), verts_idx.call(j)]
          polys << [ct, verts_top.call(j), verts_top.call(j2)]
          polys << [verts_idx.call(j), verts_idx.call(j2),
                    verts_top.call(j2), verts_top.call(j)]
        end
        verts = verts.map do |q|
          [q[0] + center[0], q[1] + center[1], q[2] + center[2]]
        end
        [verts, outward(verts, polys)]
      end

      def box(cx, cy, cz, sx, sy, sz)
        hx = sx / 2.0
        hy = sy / 2.0
        hz = sz / 2.0
        v = [[cx - hx, cy - hy, cz - hz], [cx + hx, cy - hy, cz - hz],
             [cx + hx, cy + hy, cz - hz], [cx - hx, cy + hy, cz - hz],
             [cx - hx, cy - hy, cz + hz], [cx + hx, cy - hy, cz + hz],
             [cx + hx, cy + hy, cz + hz], [cx - hx, cy + hy, cz + hz]]
        f = [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4],
             [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
        [v, outward(v, f)]
      end

      def rot_x(verts, deg)
        a = deg * Math::PI / 180.0
        c = Math.cos(a)
        s = Math.sin(a)
        verts.map { |x, y, z| [x, y * c - z * s, y * s + z * c] }
      end

      # Bola UV (kutub utara/selatan + ring lintang). Tanpa titik ganda.
      def sphere(cx, cy, cz, r, lat = 8, lon = 12)
        verts = [[cx, cy, cz + r]]
        (1...lat).each do |i|
          th = Math::PI * i / lat
          lon.times do |j|
            ph = TAU * j / lon
            verts << [cx + r * Math.sin(th) * Math.cos(ph),
                      cy + r * Math.sin(th) * Math.sin(ph),
                      cz + r * Math.cos(th)]
          end
        end
        verts << [cx, cy, cz - r]
        polys = []
        lon.times do |j|
          j2 = (j + 1) % lon
          polys << [0, 1 + j, 1 + j2]
        end
        (0...(lat - 2)).each do |i|
          base = 1 + i * lon
          lon.times do |j|
            j2 = (j + 1) % lon
            polys << [base + j, base + lon + j, base + lon + j2, base + j2]
          end
        end
        south = verts.length - 1
        base = 1 + (lat - 2) * lon
        lon.times do |j|
          j2 = (j + 1) % lon
          polys << [south, base + j2, base + j]
        end
        [verts, outward(verts, polys)]
      end

      def move(verts, dx = 0.0, dy = 0.0, dz = 0.0)
        verts.map { |x, y, z| [x + dx, y + dy, z + dz] }
      end

      def merge(parts)
        verts = []
        polys = []
        parts.each do |v, f|
          base = verts.length
          verts.concat(v)
          f.each { |fc| polys << fc.map { |i| i + base } }
        end
        [verts, polys]
      end

      # Prisma dari poligon konveks di bidang XY, diekstrusi sepanjang Z.
      def prism(pts, z0, z1)
        n = pts.length
        verts = pts.map { |x, y| [x, y, z0] } + pts.map { |x, y| [x, y, z1] }
        polys = []
        n.times do |i|
          j = (i + 1) % n
          polys << [i, j, n + j, n + i]
        end
        (1...(n - 1)).each { |k| polys << [0, k + 1, k] }
        (1...(n - 1)).each { |k| polys << [n, n + k, n + k + 1] }
        [verts, outward(verts, polys)]
      end

      # Kulit (shell) hasil loft profil luar sepanjang sumbu X, dengan
      # lubang dalam berbentuk lingkaran yang radiusnya boleh berubah tiap
      # stasiun. Hasilnya satu solid tertutup (dinding + dua tutup annulus).
      #
      # profile : array [y, z] satu putaran penuh (tanpa titik ulang)
      # cy, cz  : pusat lingkaran dalam (dalam bidang YZ)
      # stations: array [x, r] berurutan naik; r = radius lubang di x itu
      def loft_shell(profile, cy, cz, stations)
        n = profile.length
        ang = profile.map { |y, z| Math.atan2(z - cz, y - cy) }
        verts = []
        out_i = []
        in_i = []
        stations.each do |x, r|
          oi = []
          ii = []
          n.times do |k|
            y, z = profile[k]
            verts << [x, y, z]
            oi << verts.length - 1
            verts << [x, cy + r * Math.cos(ang[k]), cz + r * Math.sin(ang[k])]
            ii << verts.length - 1
          end
          out_i << oi
          in_i << ii
        end
        polys = []
        m = stations.length
        (0...(m - 1)).each do |s|
          n.times do |k|
            k2 = (k + 1) % n
            polys << [out_i[s][k], out_i[s][k2], out_i[s + 1][k2], out_i[s + 1][k]]
            polys << [in_i[s][k], in_i[s + 1][k], in_i[s + 1][k2], in_i[s][k2]]
          end
        end
        n.times do |k|
          k2 = (k + 1) % n
          polys << [out_i[0][k2], out_i[0][k], in_i[0][k], in_i[0][k2]]
          polys << [out_i[m - 1][k], out_i[m - 1][k2],
                    in_i[m - 1][k2], in_i[m - 1][k]]
        end
        [verts, outward(verts, polys)]
      end

      # Luas bertanda poligon 2D (CCW = positif).
      def signed_area(pts)
        a = 0.0
        pts.each_with_index do |q, i|
          r = pts[(i + 1) % pts.length]
          a += q[0] * r[1] - r[0] * q[1]
        end
        a / 2.0
      end

      def point_in_tri(p, a, b, c)
        d1 = (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
        d2 = (c[0] - b[0]) * (p[1] - b[1]) - (c[1] - b[1]) * (p[0] - b[0])
        d3 = (a[0] - c[0]) * (p[1] - c[1]) - (a[1] - c[1]) * (p[0] - c[0])
        neg = d1 < -1.0e-9 || d2 < -1.0e-9 || d3 < -1.0e-9
        pos = d1 > 1.0e-9 || d2 > 1.0e-9 || d3 > 1.0e-9
        !(neg && pos)
      end

      # Triangulasi poligon sederhana (ear clipping) atas indeks ke pts.
      def ear_clip(pts, indices, max_rounds = 20_000)
        idx = indices.dup
        idx.reverse! if signed_area(idx.map { |i| pts[i] }) < 0.0
        tris = []
        rounds = 0
        while idx.length > 3 && rounds < max_rounds
          rounds += 1
          n = idx.length
          clipped = false
          n.times do |k|
            i0 = idx[(k - 1) % n]
            i1 = idx[k]
            i2 = idx[(k + 1) % n]
            a = pts[i0]
            b = pts[i1]
            c = pts[i2]
            cross = (b[0] - a[0]) * (c[1] - a[1]) -
                    (b[1] - a[1]) * (c[0] - a[0])
            next if cross <= 1.0e-10
            blocked = false
            idx.each do |j|
              next if j == i0 || j == i1 || j == i2
              q = pts[j]
              next if (q[0] - a[0]).abs < 1.0e-9 && (q[1] - a[1]).abs < 1.0e-9
              next if (q[0] - b[0]).abs < 1.0e-9 && (q[1] - b[1]).abs < 1.0e-9
              next if (q[0] - c[0]).abs < 1.0e-9 && (q[1] - c[1]).abs < 1.0e-9
              # hanya titik yang benar-benar DI DALAM yang menghalangi;
              # titik di tepi (umum di jembatan lubang) tidak.
              e1 = (b[0] - a[0]) * (q[1] - a[1]) - (b[1] - a[1]) * (q[0] - a[0])
              e2 = (c[0] - b[0]) * (q[1] - b[1]) - (c[1] - b[1]) * (q[0] - b[0])
              e3 = (a[0] - c[0]) * (q[1] - c[1]) - (a[1] - c[1]) * (q[0] - c[0])
              if (e1 > 1.0e-9 && e2 > 1.0e-9 && e3 > 1.0e-9) ||
                 (e1 < -1.0e-9 && e2 < -1.0e-9 && e3 < -1.0e-9)
                blocked = true
                break
              end
            end
            next if blocked
            tris << [i0, i1, i2]
            idx.delete_at(k)
            clipped = true
            break
          end
          break unless clipped
        end
        tris << idx[0, 3] if idx.length == 3
        raise 'ear_clip tidak selesai' if idx.length > 3
        tris
      end

      # Delaunay (Bowyer-Watson). Hasil: segitiga CCW (indeks ke points).
      def delaunay(points)
        xs = points.map { |q| q[0] }
        ys = points.map { |q| q[1] }
        minx = xs.min
        maxx = xs.max
        miny = ys.min
        maxy = ys.max
        dm = [maxx - minx, maxy - miny].max * 10.0
        cx = (minx + maxx) / 2.0
        cy = (miny + maxy) / 2.0
        pts = points.dup
        s0 = pts.length
        pts << [cx - 20.0 * dm, cy - dm]
        s1 = pts.length
        pts << [cx + 20.0 * dm, cy - dm]
        s2 = pts.length
        pts << [cx, cy + 20.0 * dm]
        tris = [[s0, s1, s2]]
        (0...points.length).each do |pi|
          p = pts[pi]
          bad = []
          tris.each_with_index do |t, ti|
            bad << ti if in_circle(pts[t[0]], pts[t[1]], pts[t[2]], p)
          end
          edges = []
          bad.each do |ti|
            t = tris[ti]
            3.times { |k| edges << [t[k], t[(k + 1) % 3]] }
          end
          keep = []
          edges.each_with_index do |e, i|
            dup = false
            edges.each_with_index do |f, j|
              next if i == j
              if (e[0] == f[0] && e[1] == f[1]) ||
                 (e[0] == f[1] && e[1] == f[0])
                dup = true
                break
              end
            end
            keep << e unless dup
          end
          bad.sort.reverse_each { |ti| tris.delete_at(ti) }
          keep.each do |a, b|
            tri = [a, b, pi]
            orient = (pts[b][0] - pts[a][0]) * (pts[pi][1] - pts[a][1]) -
                     (pts[b][1] - pts[a][1]) * (pts[pi][0] - pts[a][0])
            tri = [b, a, pi] if orient < 0.0
            tris << tri
          end
        end
        tris.reject { |t| t.include?(s0) || t.include?(s1) || t.include?(s2) }
      end

      def in_circle(a, b, c, p)
        ax = a[0] - p[0]
        ay = a[1] - p[1]
        bx = b[0] - p[0]
        by = b[1] - p[1]
        cx = c[0] - p[0]
        cy = c[1] - p[1]
        det = (ax * ax + ay * ay) * (bx * cy - by * cx) -
              (bx * bx + by * by) * (ax * cy - ay * cx) +
              (cx * cx + cy * cy) * (ax * by - ay * bx)
        det > 0.0
      end

      def point_in_poly?(p, poly)
        inside = false
        n = poly.length
        n.times do |i|
          a = poly[i]
          b = poly[(i + 1) % n]
          next unless (a[1] > p[1]) != (b[1] > p[1])
          x = (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]) + a[0]
          inside = !inside if p[0] < x
        end
        inside
      end

      # Triangulasi poligon luar dengan lubang: Delaunay lalu buang
      # segitiga yang pusatnya di luar daerah / di dalam lubang, atau
      # yang sisi tengahnya menembus lubang.
      def triangulate_with_holes(outer, holes)
        pts = outer.dup
        ranges = [[0, outer.length]]
        holes.each do |h|
          base = pts.length
          h.each { |q| pts << q }
          ranges << [base, h.length]
        end
        tris = delaunay(pts)
        good = []
        tris.each do |t|
          a = pts[t[0]]
          b = pts[t[1]]
          c = pts[t[2]]
          gx = (a[0] + b[0] + c[0]) / 3.0
          gy = (a[1] + b[1] + c[1]) / 3.0
          next unless point_in_poly?([gx, gy], outer)
          ok = true
          holes.each do |h|
            cx = h.sum { |q| q[0] } / h.length.to_f
            cy = h.sum { |q| q[1] } / h.length.to_f
            rr = Math.hypot(h[0][0] - cx, h[0][1] - cy)
            next if Math.hypot(gx - cx, gy - cy) > rr
            ok = false
            break
          end
          next unless ok
          # sisi tengah tidak boleh menembus lubang
          [[a, b], [b, c], [c, a]].each do |q1, q2|
            mx = (q1[0] + q2[0]) / 2.0
            my = (q1[1] + q2[1]) / 2.0
            holes.each do |h|
              cx = h.sum { |q| q[0] } / h.length.to_f
              cy = h.sum { |q| q[1] } / h.length.to_f
              rr = Math.hypot(h[0][0] - cx, h[0][1] - cy)
              next if Math.hypot(mx - cx, my - cy) > rr
              # sisi yang kedua ujungnya di lingkaran lubang = tali
              # busur (batas lubang), bukan penembus
              on1 = (Math.hypot(q1[0] - cx, q1[1] - cy) - rr).abs < 0.5
              on2 = (Math.hypot(q2[0] - cx, q2[1] - cy) - rr).abs < 0.5
              next if on1 && on2
              ok = false
              break
            end
            break unless ok
          end
          good << t if ok
        end
        [pts, good]
      end

      # Cek watertight: setiap edge harus dipakai tepat dua kali.
      def open_edges(polys)
        count = Hash.new(0)
        polys.each do |fc|
          fc.length.times do |i|
            a = fc[i]
            b = fc[(i + 1) % fc.length]
            next if a == b
            key = a < b ? [a, b] : [b, a]
            count[key] += 1
          end
        end
        count.select { |_k, v| v != 2 }
      end

      def bbox(verts)
        lo = [1.0e12, 1.0e12, 1.0e12]
        hi = [-1.0e12, -1.0e12, -1.0e12]
        verts.each do |v|
          3.times do |i|
            lo[i] = v[i] if v[i] < lo[i]
            hi[i] = v[i] if v[i] > hi[i]
          end
        end
        [lo, hi]
      end
    end
  end
end
