# encoding: UTF-8
# Housing UCFL satu shell (tanpa boolean, tanpa CDT).
#
# Geometri:
#   - pusat boss C=(0,0), kuping di E=(+/-J/2, 0)
#   - R0 = L/2 = radius lingkaran boss = bagian tengah outline
#   - re = (H-J)/2 = radius kuping
#   - rh = N/2 = radius lubang baut
#   - rb = D/2 + 0.2 = bore
#
# Semua batas dihitung sekali (skeleton), lalu patch memakai vertex yang
# sama dari Pool. Tidak ada offset mikro dan tidak ada shell terpisah.

module Chiisa
  module PillowBlock
    module UcflShell
      module_function

      EPS = 1.0e-7

      class Pool
        attr_reader :verts

        def initialize
          @verts = []
          @map = {}
        end

        def id(pt, x)
          key = [x, pt[0], pt[1]].map { |q| (q * 10_000.0).round }.join(',')
          found = @map[key]
          return found if found
          idx = @verts.length
          @map[key] = idx
          @verts << [x, pt[0], pt[1]]
          idx
        end

        def ids(pts, x)
          pts.map { |q| id(q, x) }
        end

        def id3(q)
          key = [q[0], q[1], q[2]].map { |v| (v * 10_000.0).round }.join(',')
          found = @map[key]
          return found if found
          idx = @verts.length
          @map[key] = idx
          @verts << [q[0], q[1], q[2]]
          idx
        end
      end

      class Mesh
        attr_reader :polys, :degenerate

        def initialize(pool)
          @pool = pool
          @polys = []
          @degenerate = 0
        end

        def point(id)
          @pool.verts[id]
        end

        def normal(ids)
          n = [0.0, 0.0, 0.0]
          ids.each_with_index do |id, i|
            a = point(id)
            b = point(ids[(i + 1) % ids.length])
            n[0] += (a[1] - b[1]) * (a[2] + b[2])
            n[1] += (a[2] - b[2]) * (a[0] + b[0])
            n[2] += (a[0] - b[0]) * (a[1] + b[1])
          end
          n
        end

        def add(ids, hint)
          ids = ids.compact
          return if ids.length < 3
          return if ids.uniq.length < 3
          n = normal(ids)
          len = Math.sqrt(n[0] * n[0] + n[1] * n[1] + n[2] * n[2])
          if len < 1.0e-10
            @degenerate += 1
            return
          end
          dot = n[0] * hint[0] + n[1] * hint[1] + n[2] * hint[2]
          ids = ids.reverse if dot < 0.0
          @polys << ids
        end

        def tri(a, b, c, hint)
          add([a, b, c], hint)
        end

        def quad(a, b, c, d, hint)
          pa = point(a)
          pb = point(b)
          pc = point(c)
          pd = point(d)
          d1 = dist2(pa, pc)
          d2 = dist2(pb, pd)
          if d1 <= d2
            tri(a, b, c, hint)
            tri(a, c, d, hint)
          else
            tri(a, b, d, hint)
            tri(b, c, d, hint)
          end
        end

        def dist2(a, b)
          dx = a[0] - b[0]
          dy = a[1] - b[1]
          dz = a[2] - b[2]
          dx * dx + dy * dy + dz * dz
        end

        # Samakan winding seluruh shell lewat BFS antar-face, lalu pastikan
        # volume positif. Ini lebih kuat daripada mengandalkan hint per face.
        def orient!
          edge_map = Hash.new { |h, k| h[k] = [] }
          @polys.each_with_index do |fc, fi|
            fc.length.times do |i|
              a = fc[i]
              b = fc[(i + 1) % fc.length]
              next if a == b
              key = a < b ? [a, b] : [b, a]
              edge_map[key] << [fi, a < b ? 1 : -1]
            end
          end
          bad = edge_map.count { |_k, v| v.length != 2 }
          flip = Array.new(@polys.length)
          conflicts = 0
          @polys.length.times do |seed|
            next unless flip[seed].nil?
            flip[seed] = false
            queue = [seed]
            until queue.empty?
              fi = queue.shift
              fc = @polys[fi]
              fc.length.times do |i|
                a = fc[i]
                b = fc[(i + 1) % fc.length]
                next if a == b
                key = a < b ? [a, b] : [b, a]
                dir = a < b ? 1 : -1
                edge_map[key].each do |nf, ndir|
                  next if nf == fi
                  want = flip[fi] ^ (dir == ndir)
                  if flip[nf].nil?
                    flip[nf] = want
                    queue << nf
                  elsif flip[nf] != want
                    conflicts += 1
                  end
                end
              end
            end
          end
          @polys.each_index do |i|
            @polys[i] = @polys[i].reverse if flip[i]
          end
          vol = 0.0
          @polys.each do |fc|
            (1...(fc.length - 1)).each do |k|
              a = point(fc[0])
              b = point(fc[k])
              c = point(fc[k + 1])
              vol += (a[0] * (b[1] * c[2] - b[2] * c[1]) -
                      a[1] * (b[0] * c[2] - b[2] * c[0]) +
                      a[2] * (b[0] * c[1] - b[1] * c[0])) / 6.0
            end
          end
          @polys.map!(&:reverse) if vol < 0.0
          { :bad_edges => bad, :conflicts => conflicts, :volume => vol.abs }
        end
      end

      # Titik pada lingkaran pusat (cy,cz) radius r, sudut a0..a1 (radian).
      def arc(cy, cz, r, a0, a1, n)
        (0..n).map do |i|
          a = a0 + (a1 - a0) * i / n.to_f
          [cy + r * Math.cos(a), cz + r * Math.sin(a)]
        end
      end

      def mirror(pts, sx, sz)
        pts.map { |y, z| [sx * y, sz * z] }
      end

      def signed_area(pts)
        a = 0.0
        pts.each_with_index do |q, i|
          r = pts[(i + 1) % pts.length]
          a += q[0] * r[1] - r[0] * q[1]
        end
        a / 2.0
      end

      # Jarak radial dari origin ke batas luar poligon sayap (setelah
      # melewati lingkaran boss). Dipakai untuk membatasi fillet boss.
      def wing_radius_boundary(pts, ang, r0)
        dy = Math.cos(ang)
        dz = Math.sin(ang)
        best = nil
        pts.each_with_index do |q, i|
          r = pts[(i + 1) % pts.length]
          py = q[0]
          pz = q[1]
          ey = r[0] - py
          ez = r[1] - pz
          den = dy * ez - dz * ey
          next if den.abs < 1.0e-12
          t = (py * ez - pz * ey) / den
          u = (py * dz - pz * dy) / den
          next unless t > r0 + 1.0e-6
          next unless u >= -1.0e-9 && u <= 1.0 + 1.0e-9
          best = t if best.nil? || t < best
        end
        best || r0
      end

      def point_in_tri?(p, a, b, c)
        d1 = (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
        d2 = (c[0] - b[0]) * (p[1] - b[1]) - (c[1] - b[1]) * (p[0] - b[0])
        d3 = (a[0] - c[0]) * (p[1] - c[1]) - (a[1] - c[1]) * (p[0] - c[0])
        d1 > EPS && d2 > EPS && d3 > EPS
      end

      # Ear clipping poligon sederhana (tanpa lubang). Titik collinear tetap
      # dipertahankan supaya batas patch tidak berubah.
      def triangulate(pts, max_rounds = 20_000)
        n = pts.length
        raise 'triangulate: poligon < 3 titik' if n < 3
        idx = (0...n).to_a
        idx.reverse! if signed_area(pts) < 0.0
        tris = []
        rounds = 0
        fallback = 0
        while idx.length > 3
          rounds += 1
          raise 'triangulate: terlalu banyak putaran' if rounds > max_rounds
          m = idx.length
          best = nil
          m.times do |k|
            i0 = idx[(k - 1) % m]
            i1 = idx[k]
            i2 = idx[(k + 1) % m]
            a = pts[i0]
            b = pts[i1]
            c = pts[i2]
            cross = (b[0] - a[0]) * (c[1] - a[1]) -
                    (b[1] - a[1]) * (c[0] - a[0])
            next if cross <= EPS
            blocked = false
            idx.each do |j|
              next if j == i0 || j == i1 || j == i2
              q = pts[j]
              next if (q[0] - a[0]).abs < EPS && (q[1] - a[1]).abs < EPS
              next if (q[0] - b[0]).abs < EPS && (q[1] - b[1]).abs < EPS
              next if (q[0] - c[0]).abs < EPS && (q[1] - c[1]).abs < EPS
              if point_in_tri?(q, a, b, c)
                blocked = true
                break
              end
            end
            next if blocked
            score = [angle_at(a, b, c), cross].min
            best = [score, k] if best.nil? || score > best[0]
          end
          if best.nil?
            # Fallback: clip vertex paling konveks. Harus tidak terjadi di
            # data UCFL, tapi menjaga terminasi.
            fallback += 1
            k_best = nil
            cross_best = -1.0e30
            m.times do |k|
              i0 = idx[(k - 1) % m]
              i1 = idx[k]
              i2 = idx[(k + 1) % m]
              a = pts[i0]
              b = pts[i1]
              c = pts[i2]
              cross = (b[0] - a[0]) * (c[1] - a[1]) -
                      (b[1] - a[1]) * (c[0] - a[0])
              if cross > cross_best
                cross_best = cross
                k_best = k
              end
            end
            raise 'triangulate: tidak ada ear sama sekali' if k_best.nil?
            k = k_best
          else
            k = best[1]
          end
          i0 = idx[(k - 1) % m]
          i1 = idx[k]
          i2 = idx[(k + 1) % m]
          tris << [i0, i1, i2]
          idx.delete_at(k)
        end
        tris << [idx[0], idx[1], idx[2]]
        [tris, fallback]
      end

      def angle_at(a, b, c)
        v1 = [a[0] - b[0], a[1] - b[1]]
        v2 = [c[0] - b[0], c[1] - b[1]]
        l1 = Math.hypot(v1[0], v1[1])
        l2 = Math.hypot(v2[0], v2[1])
        return 0.0 if l1 < EPS || l2 < EPS
        cs = (v1[0] * v2[0] + v1[1] * v2[1]) / (l1 * l2)
        cs = 1.0 if cs > 1.0
        cs = -1.0 if cs < -1.0
        Math.acos(cs)
      end

      # Bangun housing UCFL. Mengembalikan [verts, polys, info].
      def build(p, opts = {})
        r0 = p[:r_b].to_f
        d = p[:j].to_f / 2.0
        re = p[:ear_r].to_f
        rh = p[:n].to_f / 2.0
        rb = p[:ro].to_f + 0.2
        a1 = p[:a1].to_f
        a2 = p[:a2].to_f
        raise 'UCFL: A2 harus > A1' unless a2 > a1
        ratio = (r0 - re) / d
        raise 'UCFL: rasio singgung di luar 0..1' unless ratio > 0.0 && ratio < 1.0
        theta = Math.acos(ratio)

        n_wing = 16
        n_top = 12
        n_ear = 16
        n_hole = 48

        pool = Pool.new
        mesh = Mesh.new(pool)

        # ---- skeleton lingkaran boss (R0) ----
        wing_plus = arc(0.0, 0.0, r0, -theta, theta, 2 * n_wing)
        top_arc = arc(0.0, 0.0, r0, theta, Math::PI - theta, n_top)
        wing_minus = arc(0.0, 0.0, r0, Math::PI - theta,
                         Math::PI + theta, 2 * n_wing)
        bottom_arc = arc(0.0, 0.0, r0, Math::PI + theta,
                         2.0 * Math::PI - theta, n_top)

        boss_pts = []
        boss_pts.concat(wing_plus[0..-2])
        boss_pts.concat(top_arc[0..-2])
        boss_pts.concat(wing_minus[0..-2])
        boss_pts.concat(bottom_arc[0..-2])
        boss_angles = boss_pts.map { |y, z| Math.atan2(z, y) }
        boss_angles = boss_angles.map { |a| a < 0.0 ? a + 2.0 * Math::PI : a }
        bore_pts = boss_angles.map do |a|
          [rb * Math.cos(a), rb * Math.sin(a)]
        end

        boss0 = pool.ids(boss_pts, 0.0)
        boss1 = pool.ids(boss_pts, a1)
        boss2 = pool.ids(boss_pts, a2)
        bore0 = pool.ids(bore_pts, 0.0)
        bore2 = pool.ids(bore_pts, a2)

        # ---- skeleton kuping ----
        # base = kuping kanan, sisi atas
        hole_arc_base = arc(d, 0.0, rh, Math::PI, 0.0, n_hole / 2)
        boss_arc_base = arc(0.0, 0.0, r0, theta, 0.0, n_wing)
        p_base = [r0, 0.0]
        tc_base = [r0 * Math.cos(theta), r0 * Math.sin(theta)]

        f_target = opts[:fillet] == false ? 0.0 : 0.5 * (a2 - a1)
        clear = [0.4, 0.01 * r0].max

        # ---- bead: punggungan sempit di tepi pelat ----
        # Lebar kaki total dibatasi 0.45 x (re-rh) supaya tidak menyentuh
        # lubang baut. Titik mulai di sudut alpha, yaitu tempat kaki bead
        # lewat di luar dasar fillet boss.
        bead_on = opts[:bead] != false
        bead_tf = 0.45 * (re - rh)
        bead_hb = 0.45 * (a2 - a1)
        bead_hb = 0.6 if bead_hb < 0.6
        bead_hb = 2.2 if bead_hb > 2.2
        ca = (r0 - bead_tf) / (r0 + f_target + 1.2)
        ca = 0.995 if ca >= 1.0
        alpha = theta - Math.acos(ca)
        alpha = 3.0 * Math::PI / 180.0 if alpha < 3.0 * Math::PI / 180.0
        alpha = theta if alpha > theta

        n_tan = 5
        n_arc = 2 * n_ear
        desc = [[:cut, 1.0]]
        n_tan.times { |j| desc << [:tan, (j + 1.0) / (n_tan + 1.0), 1.0] }
        (0..n_arc).each { |j| desc << [:arc, theta - 2.0 * theta * j / n_arc] }
        n_tan.times { |j| desc << [:tan, 1.0 - (j + 1.0) / (n_tan + 1.0), -1.0] }
        desc << [:cut, -1.0]
        g = { :theta => theta, :r0 => r0, :re => re, :d => d, :alpha => alpha }
        mid_i = desc.index { |dd| dd[0] == :arc && dd[1].abs < 1.0e-9 }
        raise 'UCFL: sampel sumbu kuping hilang' if mid_i.nil?

        ref = desc.map { |dd| chain_point(dd, 0.0, g) }
        cum = [0.0]
        (1...ref.length).each do |i|
          cum << cum[-1] + Math.hypot(ref[i][0] - ref[i - 1][0],
                                      ref[i][1] - ref[i - 1][1])
        end
        span = cum[-1]
        fade = bead_on ? [0.16 * span, 6.0].min : 0.0
        fade = 1.0e-6 if fade < 1.0e-6
        wf = cum.map do |s|
          next 0.0 unless bead_on
          q = [s, span - s].min / fade
          q = 0.0 if q < 0.0
          q = 1.0 if q > 1.0
          q * q * (3.0 - 2.0 * q)
        end
        prof = bead_profile(bead_tf, bead_hb)

        wing_base = []
        wing_base << p_base
        wing_base.concat(hole_arc_base)
        wing_base.concat(ref[0..mid_i].reverse)
        wing_base << tc_base
        wing_base.concat(boss_arc_base[1..-2])

        # ---- fillet boss: batas sayap depan ditarik ke dalam, profil
        # seperempat lingkaran dari R0 (x=A1+f) ke rf (x=A1). Batas
        # radial dibatasi oleh lubang/tangent supaya tidak keluar outline.
        rf_for = lambda do |ang|
          aa = ang.abs
          rbnd = wing_radius_boundary(wing_base, aa, r0)
          rf = [r0 + f_target, rbnd - clear].min
          rf = r0 if rf - r0 < 0.3
          rf < r0 ? r0 : rf
        end

        fillet_arc_base = boss_arc_base.map do |y, z|
          a = Math.atan2(z, y)
          rf = rf_for.call(a)
          [rf * Math.cos(a), rf * Math.sin(a)]
        end
        p_front = fillet_arc_base[-1]

        # ---- cap sayap + band bead + dinding luar, per kuping ----
        [1.0, -1.0].each do |sx|
          grid = prof.map do |tk, dx|
            desc.each_with_index.map do |dd, i|
              q = chain_point(dd, wf[i] * tk, g)
              [a1 + wf[i] * dx, sx * q[0], q[1]]
            end
          end
          grid2 = grid.map { |row| row.map { |q| [q[1], q[2]] } }

          hole2 = mirror(hole_arc_base, sx, 1.0)
          boss_int = mirror(boss_arc_base[1..-2], sx, 1.0)
          fil_int = mirror(fillet_arc_base[1..-2], sx, 1.0)
          p_s = [sx * p_base[0], p_base[1]]
          pf_s = [sx * p_front[0], p_front[1]]
          tc_s = [sx * tc_base[0], tc_base[1]]

          back_hi = [p_s] + hole2 + grid2[0][0..mid_i].reverse + [tc_s] + boss_int
          front_hi = [pf_s] + hole2 + grid2[-1][0..mid_i].reverse + [tc_s] + fil_int
          loops = [[back_hi, 0.0, [-1.0, 0.0, 0.0]],
                   [mirror(back_hi, 1.0, -1.0), 0.0, [-1.0, 0.0, 0.0]],
                   [front_hi, a1, [1.0, 0.0, 0.0]],
                   [mirror(front_hi, 1.0, -1.0), a1, [1.0, 0.0, 0.0]]]
          loops.each do |loop_pts, x, hint|
            tris, fallback = triangulate(loop_pts)
            raise 'UCFL: fallback ear clipping' if fallback > 0
            ids = pool.ids(loop_pts, x)
            tris.each do |i0, i1, i2|
              mesh.tri(ids[i0], ids[i1], ids[i2], hint)
            end
          end

          # dinding luar pelat: outline 0..A1 (dibelah di titik potong bead)
          outline = [tc_s] + grid2[0] + [[sx * tc_base[0], -tc_base[1]]]
          ids0 = outline.map { |q| pool.id(q, 0.0) }
          ids1 = outline.map { |q| pool.id(q, a1) }
          (outline.length - 1).times do |i|
            mq = [(outline[i][0] + outline[i + 1][0]) / 2.0,
                  (outline[i][1] + outline[i + 1][1]) / 2.0]
            mesh.quad(ids0[i], ids0[i + 1], ids1[i + 1], ids1[i],
                      [0.0, mq[0], mq[1]])
          end

          # permukaan bead: grid (stasiun profil x sampel rantai)
          (prof.length - 1).times do |k|
            (0...(desc.length - 1)).each do |i|
              a = pool.id3(grid[k][i])
              b = pool.id3(grid[k][i + 1])
              c = pool.id3(grid[k + 1][i + 1])
              dd = pool.id3(grid[k + 1][i])
              hint = [1.0, 0.0, 0.0]
              if a == dd && b == c
                next
              elsif a == dd
                mesh.tri(a, b, c, hint)
              elsif b == c
                mesh.tri(a, b, dd, hint)
              else
                mesh.quad(a, b, c, dd, hint)
              end
            end
          end
        end

        # ---- annulus boss belakang & puncak ----
        2.times do |k|
          inner = k.zero? ? bore0 : bore2
          outer = k.zero? ? boss0 : boss2
          hint = k.zero? ? [-1.0, 0.0, 0.0] : [1.0, 0.0, 0.0]
          n = inner.length
          n.times do |i|
            j = (i + 1) % n
            mesh.quad(inner[i], outer[i], outer[j], inner[j], hint)
          end
        end

        # ---- dinding lubang baut ----
        [1.0, -1.0].each do |sx|
          ring = arc(sx * d, 0.0, rh, 0.0, 2.0 * Math::PI, n_hole)
          ring = ring[0..-2]
          h0 = pool.ids(ring, 0.0)
          h1 = pool.ids(ring, a1)
          n = h0.length
          n.times do |i|
            j = (i + 1) % n
            mid = [ (pool.verts[h0[i]][1] + pool.verts[h0[j]][1]) / 2.0,
                    (pool.verts[h0[i]][2] + pool.verts[h0[j]][2]) / 2.0 ]
            hint = [-mid[0] + sx * d, -mid[1], 0.0]
            mesh.quad(h0[i], h0[j], h1[j], h1[i], hint)
          end
        end

        # ---- dinding bore ----
        n = bore0.length
        n.times do |i|
          j = (i + 1) % n
          mid = [ (pool.verts[bore0[i]][1] + pool.verts[bore0[j]][1]) / 2.0,
                  (pool.verts[bore0[i]][2] + pool.verts[bore0[j]][2]) / 2.0 ]
          hint = [-mid[0], -mid[1], 0.0]
          mesh.quad(bore0[i], bore0[j], bore2[j], bore2[i], hint)
        end

        # ---- dinding boss atas/bawah (bagian luar hull) ----
        [top_arc, bottom_arc].each do |pts|
          (pts.length - 1).times do |i|
            j = i + 1
            mid = [ (pts[i][0] + pts[j][0]) / 2.0,
                    (pts[i][1] + pts[j][1]) / 2.0 ]
            hint = [0.0, mid[0], mid[1]]
            a = pool.id(pts[i], 0.0)
            b = pool.id(pts[j], 0.0)
            c = pool.id(pts[j], a1)
            dd = pool.id(pts[i], a1)
            mesh.quad(a, b, c, dd, hint)
            a = pool.id(pts[i], a1)
            b = pool.id(pts[j], a1)
            c = pool.id(pts[j], a2)
            dd = pool.id(pts[i], a2)
            mesh.quad(a, b, c, dd, hint)
          end
        end

        # ---- dinding boss di sisi sayap, mulai dari puncak fillet ----
        kfil = 3
        plus_rings = Array.new(kfil + 1) { [] }
        wing_plus.each do |y, z|
          a = Math.atan2(z, y)
          rf = rf_for.call(a)
          f = rf - r0
          (0..kfil).each do |k|
            frac = k.to_f / kfil
            phi = frac * Math::PI / 2.0
            # fillet cekung: vertikal di dinding boss, horizontal di pelat
            rad = r0 + f * (1.0 - Math.cos(phi))
            x = a1 + f * (1.0 - Math.sin(phi))
            plus_rings[k] << [x, rad * Math.cos(a), rad * Math.sin(a)]
          end
        end
        minus_rings = plus_rings.map do |ring|
          ring.map { |q| [q[0], -q[1], q[2]] }.reverse
        end
        plus_ids = plus_rings.map { |ring| ring.map { |q| pool.id3(q) } }
        minus_ids = minus_rings.map { |ring| ring.map { |q| pool.id3(q) } }

        # strip fillet (dua sisi sayap)
        [plus_ids, minus_ids].each do |rings|
          kfil.times do |k|
            (rings[k].length - 1).times do |i|
              j = i + 1
              pa = pool.verts[rings[k][i]]
              pb = pool.verts[rings[k + 1][i]]
              pc = pool.verts[rings[k + 1][j]]
              pd = pool.verts[rings[k][j]]
              mid = [ (pa[1] + pc[1]) / 2.0, (pa[2] + pc[2]) / 2.0 ]
              hint = [0.0, mid[0], mid[1]]
              mesh.quad(rings[k][i], rings[k][j], rings[k + 1][j],
                        rings[k + 1][i], hint)
            end
          end
        end

        # dinding boss dari puncak fillet ke A2
        [[plus_ids[0], wing_plus], [minus_ids[0], wing_minus]].each do |top, pts|
          (top.length - 1).times do |i|
            j = i + 1
            mid = [ (pts[i][0] + pts[j][0]) / 2.0,
                    (pts[i][1] + pts[j][1]) / 2.0 ]
            hint = [0.0, mid[0], mid[1]]
            a = top[i]
            b = top[j]
            c = pool.id(pts[j], a2)
            dd = pool.id(pts[i], a2)
            mesh.quad(a, b, c, dd, hint)
          end
        end

        oi = mesh.orient!
        used = Array.new(pool.verts.length, false)
        mesh.polys.each { |fc| fc.each { |i| used[i] = true } }
        remap = Array.new(pool.verts.length)
        verts = []
        pool.verts.each_with_index do |v, i|
          next unless used[i]
          remap[i] = verts.length
          verts << v
        end
        polys = mesh.polys.map { |fc| fc.map { |i| remap[i] } }
        [verts, polys, { :degenerate => mesh.degenerate,
                          :theta => theta,
                          :bad_edges => oi[:bad_edges],
                          :conflicts => oi[:conflicts],
                          :signed_volume => oi[:volume],
                          :orphans => used.count(false) }]
      end

      # Profil bead: [jarak dari tepi, tinggi di atas pelat].
      def bead_profile(width, height)
        c = 0.16 * width
        w = 0.46 * width
        [[0.0, 0.0], [c, height], [c + w, height], [width, 0.0]]
      end

      # Satu titik rantai hull ter-offset sejauh u (kuping kanan, dari
      # potong atas ke potong bawah lewat busur kuping).
      def chain_point(dd, u, g)
        theta = g[:theta]
        rr = g[:re] - u
        rad = (g[:r0] - u) / Math.cos(theta - g[:alpha])
        cy = rad * Math.cos(g[:alpha])
        cz = rad * Math.sin(g[:alpha])
        case dd[0]
        when :cut
          [cy, dd[1] * cz]
        when :tan
          q = dd[1]
          ty = g[:d] + rr * Math.cos(theta)
          tz = rr * Math.sin(theta)
          [cy + q * (ty - cy), dd[2] * (cz + q * (tz - cz))]
        else
          a = dd[1]
          [g[:d] + rr * Math.cos(a), rr * Math.sin(a)]
        end
      end
    end
  end
end
