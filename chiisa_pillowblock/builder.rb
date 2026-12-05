# encoding: UTF-8
# Builder pillow block UCP: alas + rumah arch (loft, tanpa boolean),
# insert bearing UC, dan stub shaft. Semua mesh murni, satuan mm.
#
# Sumbu shaft = X. Alas di z = 0. Sumbu bore di z = H (center height).
# Panjang alas L = Y, lebar alas A = X.
#
# v0.2: alas rata (tanpa relief bawah), slot baut berbentuk stadium
# (N lebar, N1 panjang, searah L), dan dinding rumah vertikal (tanpa flare).

require File.join(File.dirname(__FILE__), 'ucfl_shell')

module Chiisa
  module PillowBlock
    module Builder
      module_function

      # Set screw (baut penjepit shaft di inner ring).
      #
      # face  = jarak sumbu baut dari muka depan inner ring
      # embed = kedalaman tanam ke dalam inner ring
      # out   = panjang yang menonjol keluar dari permukaan inner ring
      #
      # Ukuran dan posisi mengikuti tabel UC (ds dan S2):
      #   UCP201-204  M5  4 mm  (S2 5 mm digeser 1 mm supaya lepas dari
      #                          ring pengisi yang mulai 8,5 mm dari tengah)
      #   UCP205-213  M5  5 mm
      #   UCP214-217  M12 12 mm
      #   UCP218      M12 15 mm
      #   UCP317-319  M16 16 mm
      #   UCP320-322  M18 20 mm
      #   UCP324      M18 20 mm
      #   UCP326-328  M20 22 mm
      # Kalau face membuat baut menyentuh/menembus ring pengisi, face
      # otomatis ditarik maju supaya sisa celah minimal 0,5 mm.
      def screw_spec(number, b, bc)
        n = number.to_i
        sc =
          if n <= 204
            { :d => 5.0, :face => 4.0, :embed => 6.0, :out => 4.0 }
          elsif n <= 213
            { :d => 5.0, :face => 5.0, :embed => 6.0, :out => 4.0 }
          elsif n <= 217
            { :d => 12.0, :face => 12.0, :embed => 7.5, :out => 8.0 }
          elsif n == 218
            { :d => 12.0, :face => 15.0, :embed => 7.5, :out => 8.0 }
          elsif n <= 319
            { :d => 16.0, :face => 16.0, :embed => 10.0, :out => 10.0 }
          elsif n <= 324
            { :d => 18.0, :face => 20.0, :embed => 11.0, :out => 11.0 }
          else
            { :d => 20.0, :face => 22.0, :embed => 12.0, :out => 12.0 }
          end
        max_face = (b - bc) / 2.0 - sc[:d] / 2.0 - 0.5
        sc[:face] = max_face if sc[:face] > max_face
        sc
      end

      # Dimensi turunan yang tidak ada di katalog.
      def params(number)
        u = Data.unit(number)
        h = u[:h].to_f
        l = u[:l].to_f
        a = u[:a].to_f
        j = u[:j].to_f
        n = u[:n].to_f
        n1 = u[:n1].to_f
        h1 = u[:h1].to_f
        h2 = u[:h2].to_f
        bd = u[:bd].to_f
        bc = u[:bc].to_f

        r2 = h2 - h                    # radius luar arch
        rs = bd / 2.0 + 0.5            # radius dudukan bola
        rc = bd / 2.0 + 1.5            # radius relief (muka)
        ws = [bc + 2.0, 0.55 * a].min  # lebar dudukan

        # Rumah arch: dinding vertikal, lebar = 2*R2, duduk di alas tengah.
        w = 2.0 * r2
        y_pad = [w / 2.0 - 0.5, j / 2.0 - n1 / 2.0 - 2.0].min

        h_mid = [h1 - 3.0, h - rs - 2.5].min
        h_mid = 3.5 if h_mid < 3.5
        z_dome = [h_mid - 1.0, h - rc - 2.5].min
        depth = [[0.82 * a, bc + 0.30 * a].max, a - 2.0].min

        # bearing
        ro = bd / 2.0
        ri = u[:d].to_f / 2.0
        r_ir = ri + 0.30 * (ro - ri)
        r_or = ri + 0.62 * (ro - ri)
        sc = screw_spec(number.to_i, u[:b].to_f, u[:bc].to_f)
        # Jangan sampai baut menembus bore: sisa dinding minimal 0,5 mm.
        sc[:embed] = [sc[:embed], r_ir - ri - 0.5].min
        x_screw = -u[:b].to_f / 2.0 + sc[:face]

        {
          :number => number.to_i, :d => u[:d].to_f, :h => h, :l => l,
          :a => a, :j => j, :n => n, :n1 => n1, :h1 => h1, :h2 => h2,
          :b => u[:b].to_f, :s => u[:s].to_f, :bolt => u[:bolt],
          :mass_catalog => u[:mass], :bd => bd, :bc => bc,
          :r2 => r2, :rs => rs, :rc => rc, :ws => ws, :w => w,
          :y_pad => y_pad, :h_mid => h_mid, :z_dome => z_dome,
          :depth => depth, :ro => ro, :ri => ri, :r_ir => r_ir,
          :r_or => r_or, :x_screw => x_screw, :corner_r => 5.0,
          :screw_d => sc[:d], :screw_embed => sc[:embed],
          :screw_out => sc[:out],
          :slot_x0 => -n1 / 2.0, :slot_x1 => n1 / 2.0
        }
      end

      # Profil arch di bidang YZ: setengah lingkaran + dinding vertikal.
      def dome_profile(p, arc_n = 48, side_n = 8, bot_n = 24)
        r2 = p[:r2]
        h = p[:h]
        zb = p[:z_dome]
        pts = []
        (0..arc_n).each do |i|
          ang = Math::PI * i / arc_n
          pts << [r2 * Math.cos(ang), h + r2 * Math.sin(ang)]
        end
        (1..side_n).each do |i|
          pts << [-r2, h + (zb - h) * i / side_n]
        end
        (1...bot_n).each do |i|
          pts << [-r2 + 2.0 * r2 * i / bot_n, zb]
        end
        (1...side_n).each do |i|
          pts << [r2, zb + (h - zb) * i / side_n]
        end
        pts
      end

      # Stasiun sepanjang X untuk lubang bore (dudukan bola + relief).
      def bore_stations(p)
        rc = p[:rc]
        rs = p[:rs]
        ws = p[:ws]
        xd = p[:depth] / 2.0
        half = ws / 2.0
        st = [[-xd, rc], [-half, rc]]
        n = 6
        (0..n).each do |i|
          x = -half + 2.0 * half * i / n
          st << [x, Math.sqrt([rs * rs - x * x, 0.0].max)]
        end
        st << [half, rc]
        st << [xd, rc]
        st
      end

      def dome_mesh(p)
        prof = dome_profile(p)
        st = bore_stations(p)
        Geom.loft_shell(prof, 0.0, p[:h], st)
      end

      # Kaki (foot): kotak dengan slot stadium + dua sudut luar rounded R5.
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
        parts << Geom.box(0.0, 0.0, p[:h_mid] / 2.0, p[:depth] - 0.6,
                          2.0 * p[:y_pad], p[:h_mid])
        Geom.merge(parts)
      end

      def bearing_outer_mesh(p, seg = 48)
        ro = p[:ro]
        r_or = p[:r_or]
        bc = p[:bc]
        prof = [[r_or, -bc / 2.0]]
        n = 8
        (0..n).each do |i|
          x = -bc / 2.0 + bc * i / n
          prof << [Math.sqrt([ro * ro - x * x, 0.01].max), x]
        end
        prof << [r_or, bc / 2.0]
        v, f = Geom.revolve(prof, seg, :x)
        [Geom.move(v, 0.0, 0.0, p[:h]), f]
      end

      def bearing_inner_mesh(p, seg = 48)
        b = p[:b]
        prof = [[p[:ri], -b / 2.0], [p[:r_ir], -b / 2.0],
                [p[:r_ir], b / 2.0], [p[:ri], b / 2.0]]
        v, f = Geom.revolve(prof, seg, :x)
        [Geom.move(v, 0.0, 0.0, p[:h]), f]
      end

      # Penutup rongga antara inner dan outer ring (biar bearing tidak
      # kelihatan berongga). Menembus 0,2-0,5 mm ke kedua ring.
      def bearing_fill_mesh(p)
        bc = p[:bc]
        prof = [[p[:r_ir] - 0.5, -bc / 2.0],
                [p[:r_or] + 0.5, -bc / 2.0],
                [p[:r_or] + 0.5, bc / 2.0],
                [p[:r_ir] - 0.5, bc / 2.0]]
        v, f = Geom.revolve(prof, 48, :x)
        [Geom.move(v, 0.0, 0.0, p[:h]), f]
      end

      def bearing_seal_mesh(p)
        x0 = p[:bc] / 2.0 - 0.6
        parts = []
        [-1.0, 1.0].each do |sgn|
          x = sgn * x0
          prof = [[p[:r_or] - 1.2, x - 0.5], [p[:r_or], x - 0.5],
                  [p[:r_or], x + 0.5], [p[:r_or] - 1.2, x + 0.5]]
          parts << Geom.revolve(prof, 40, :x)
        end
        v, f = Geom.merge(parts)
        [Geom.move(v, 0.0, 0.0, p[:h]), f]
      end

      def set_screw_mesh(p)
        x_s = p[:x_screw]
        rh = p[:screw_d] / 2.0
        k = p[:screw_d] / 5.0
        r0 = p[:r_ir] - p[:screw_embed]
        r1 = p[:r_ir] + p[:screw_out]
        parts = []
        [90.0, 330.0].each do |ang|
          v, f = Geom.cylinder(rh, r0, r1, 12, :z)
          v = Geom.rot_x(v, ang - 90.0)
          v = Geom.move(v, x_s, 0.0, p[:h])
          parts << [v, f]
          v, f = Geom.cylinder(rh * 0.62, r1 - 0.8 * k, r1 + 0.2 * k, 6, :z)
          v = Geom.rot_x(v, ang - 90.0)
          v = Geom.move(v, x_s, 0.0, p[:h])
          parts << [v, f]
        end
        Geom.merge(parts)
      end

      # Bola bola bearing (satu ring di antara inner dan outer ring).
      def bearing_balls_mesh(p)
        rp = (p[:r_ir] + p[:r_or]) / 2.0
        rb = 0.58 * (p[:r_or] - p[:r_ir])
        n = 10
        parts = []
        n.times do |i|
          ang = 2.0 * Math::PI * i / n
          parts << Geom.sphere(0.0, rp * Math.cos(ang),
                               p[:h] + rp * Math.sin(ang), rb, 8, 12)
        end
        Geom.merge(parts)
      end

      def nipple_mesh(p)
        h2 = p[:h2]
        r = 2.5 + 0.012 * p[:d]
        parts = []
        parts << Geom.cylinder(r, h2 - 3.0, h2 + 6.0, 16, :z, [0.0, 0.0, 0.0])
        parts << Geom.cylinder(r * 1.45, h2 + 6.0, h2 + 9.0, 6, :z)
        parts << Geom.cylinder(r * 0.7, h2 + 9.0, h2 + 12.0, 12, :z)
        Geom.merge(parts)
      end

      def shaft_mesh(p)
        len = [2.5 * p[:d], p[:b] + 20.0].max
        v, f = Geom.cylinder(p[:ri], -len / 2.0, len / 2.0, 40, :x)
        [Geom.move(v, 0.0, 0.0, p[:h]), f]
      end

      def build(number, opts = {})
        p = params(number)
        with_bearing = opts[:bearing] != false
        with_shaft = opts[:shaft] == true
        with_nipple = opts[:nipple] != false

        verts = []
        polys = []
        groups = []
        add = lambda do |name, vf, color, dens|
          v, f = vf
          raise "mesh kosong: #{name}" if v.empty?
          start = verts.length
          verts.concat(v)
          f.each { |fc| polys << fc.map { |i| i + start } }
          groups << { :name => name, :start => start, :count => v.length,
                      :color => color, :density => dens }
        end

        add.call('base', plate_mesh(p), Data::COLORS['base'],
                 Data::DENSITY[:housing])
        add.call('dome', dome_mesh(p), Data::COLORS['dome'],
                 Data::DENSITY[:housing])
        add.call('nipple', nipple_mesh(p), Data::COLORS['nipple'],
                 Data::DENSITY[:bearing]) if with_nipple
        if with_bearing
          add.call('bearing_outer', bearing_outer_mesh(p),
                   Data::COLORS['bearing_outer'], Data::DENSITY[:bearing])
          add.call('bearing_inner', bearing_inner_mesh(p),
                   Data::COLORS['bearing_inner'], Data::DENSITY[:bearing])
          add.call('bearing_fill', bearing_fill_mesh(p),
                   Data::COLORS['bearing_inner'], 1.0)
          add.call('screw', set_screw_mesh(p), Data::COLORS['screw'],
                   Data::DENSITY[:bearing])
        end
        if with_shaft
          add.call('shaft', shaft_mesh(p), Data::COLORS['shaft'],
                   Data::DENSITY[:shaft])
        end

        total_vol = 0.0
        total_mass = 0.0
        groups.each do |grp|
          base = grp[:start]
          sv = verts[base, grp[:count]]
          sf = []
          polys.each do |fc|
            next unless fc[0] >= base && fc[0] < base + grp[:count]
            sf << fc.map { |i| i - base }
          end
          vol = Geom.volume(sv, sf).abs
          grp[:volume] = vol
          grp[:mass] = vol / 1000.0 * grp[:density] / 1000.0
          total_vol += vol
          total_mass += grp[:mass]
        end

        {
          :number => number.to_i,
          :label => Data.label(number),
          :verts => verts, :polys => polys, :groups => groups,
          :volume => total_vol, :mass => total_mass,
          :params => p, :meta => Data.unit(number),
          :opts => { :bearing => with_bearing, :shaft => with_shaft,
                     :nipple => with_nipple }
        }
      end

      def bbox(data)
        Geom.bbox(data[:verts])
      end

      # ================= UCF (4-bolt flange) =================

      # Set screw UCF: ukuran mengikuti shaft (sama dengan tangga UCP),
      # posisi diukur dari muka depan inner ring (x = B).
      def ucf_screw_spec(d, b, s, bc)
        sc = if d <= 20.0
               { :d => 5.0, :face => 4.0, :embed => 6.0, :out => 4.0 }
             elsif d <= 65.0
               { :d => 5.0, :face => 5.0, :embed => 6.0, :out => 4.0 }
             else
               { :d => 12.0, :face => 12.0, :embed => 7.5, :out => 8.0 }
             end
        max_face = b - (s + bc / 2.0) - sc[:d] / 2.0 - 0.5
        sc[:face] = max_face if sc[:face] > max_face
        sc
      end

      def params_ucf(number)
        u = Data.ucf(number)
        ro = u[:bd].to_f / 2.0
        ri = u[:d].to_f / 2.0
        r_ir = ri + 0.30 * (ro - ri)
        r_or = ri + 0.62 * (ro - ri)
        # Boss: diameter luar = J (permintaan user 2026-11-30), bukan
        # D/2 + 3,5 yang terlalu tipis.
        boss_r = u[:j].to_f / 2.0
        sc = ucf_screw_spec(u[:d].to_f, u[:b].to_f, u[:s].to_f, u[:bc].to_f)
        sc[:embed] = [sc[:embed], r_ir - ri - 0.5].min
        h2 = u[:l].to_f / 2.0
        # Lobus sudut = lingkaran yang menyinggung kedua tepi flange,
        # pusatnya di lubang baut -> radius = L/2 - J/2. Lebar rusuk X
        # = diameter lobus ini (sisi rusuk menyinggung lingkaran).
        corner_r = h2 - u[:j].to_f / 2.0
        {
          :type => :ucf, :number => number.to_i, :d => u[:d].to_f,
          :l => u[:l].to_f, :a => u[:a].to_f, :j => u[:j].to_f,
          :n => u[:n].to_f, :a1 => u[:a1].to_f, :a2 => u[:a2].to_f,
          :a0 => u[:a0].to_f, :b => u[:b].to_f, :s => u[:s].to_f,
          :bolt => u[:bolt], :mass_catalog => u[:mass],
          :bd => u[:bd].to_f, :bc => u[:bc].to_f, :housing => u[:housing],
          :ro => ro, :ri => ri, :r_ir => r_ir, :r_or => r_or,
          :boss_r => boss_r, :corner_r => corner_r, :h => 0.0,
          :pad_in => u[:j].to_f / 2.0 - u[:n].to_f / 2.0 - 2.0,
          :screw_d => sc[:d], :screw_face => sc[:face],
          :screw_embed => sc[:embed], :screw_out => sc[:out]
        }
      end

      # Poligon "palang" = bujur sangkar L dikurangi 4 sudut (pad).
      def ucf_cross_poly(p)
        b = p[:pad_in]
        h = p[:l] / 2.0
        [[-b, h], [b, h], [b, b], [h, b], [h, -b], [b, -b],
         [b, -h], [-b, -h], [-b, -b], [-h, -b], [-h, b], [-b, b]]
      end

      # Cincin 2D (lingkaran dalam + poligon luar star-shaped) di bidang YZ,
      # diekstrusi x0..x1. Titik luar dicari lewat ray-cast ke poligon.
      def plate_ring(cx, cz, r_in, poly, x0, x1, seg = 48)
        angs = poly.map { |y, z| Math.atan2(z - cz, y - cx) }
        seg.times { |k| angs << Geom::TAU * k / seg }
        angs = angs.map { |a| a < 0.0 ? a + Geom::TAU : a }.sort
        uniq = []
        angs.each do |a|
          next if !uniq.empty? && (a - uniq[-1]).abs < 1.0e-9
          uniq << a
        end
        uniq.pop if uniq.length > 1 && (uniq.first + Geom::TAU - uniq.last).abs < 1.0e-9
        angs = uniq
        m = angs.length
        inner = []
        outer = []
        angs.each do |a|
          dy = Math.cos(a)
          dz = Math.sin(a)
          inner << [cx + r_in * dy, cz + r_in * dz]
          best = nil
          poly.length.times do |i|
            py, pz = poly[i]
            qy, qz = poly[(i + 1) % poly.length]
            ey = qy - py
            ez = qz - pz
            den = dy * ez - dz * ey
            next if den.abs < 1.0e-12
            t = ((py - cx) * ez - (pz - cz) * ey) / den
            u = ((py - cx) * dz - (pz - cz) * dy) / den
            next unless t > 1.0e-9 && u >= -1.0e-9 && u <= 1.0 + 1.0e-9
            best = t if best.nil? || t < best
          end
          raise 'plate_ring: ray tidak kena poligon' if best.nil?
          outer << [cx + best * dy, cz + best * dz]
        end
        verts = []
        it = []
        ot = []
        ib = []
        ob = []
        m.times do |i|
          it << verts.length
          verts << [x0, inner[i][0], inner[i][1]]
        end
        m.times do |i|
          ot << verts.length
          verts << [x0, outer[i][0], outer[i][1]]
        end
        m.times do |i|
          ib << verts.length
          verts << [x1, inner[i][0], inner[i][1]]
        end
        m.times do |i|
          ob << verts.length
          verts << [x1, outer[i][0], outer[i][1]]
        end
        polys = []
        m.times do |i|
          j = (i + 1) % m
          polys << [it[i], ot[i], ot[j], it[j]]
          polys << [ib[j], ob[j], ob[i], ib[i]]
          polys << [ot[i], ob[i], ob[j], ot[j]]
          polys << [it[j], ib[j], ib[i], it[i]]
        end
        [verts, Geom.outward(verts, polys)]
      end

      # Flange dasar setebal A1: palang tengah + 4 pad sudut. Sudut luar
      # adalah busur lingkaran lobus (pusat di lubang baut, menyinggung
      # kedua tepi flange).
      def ucf_plate_mesh(p)
        a1 = p[:a1]
        b = p[:pad_in]
        h = p[:l] / 2.0
        jc = p[:j] / 2.0
        r = p[:corner_r]
        arc = (1..8).map do |k|
          a = Math::PI / 2.0 * k / 8.0
          [jc + r * Math.cos(a), jc + r * Math.sin(a)]
        end
        base_poly = [[b, b], [h, b], [h, jc]] + arc + [[b, h]]
        parts = []
        parts << plate_ring(0.0, 0.0, p[:ro] + 0.8, ucf_cross_poly(p), 0.0, a1)
        [[1, 1], [1, -1], [-1, 1], [-1, -1]].each do |sy, sz|
          poly = base_poly.map { |y, z| [y * sy, z * sz] }
          parts << plate_ring(jc * sy, jc * sz, p[:n] / 2.0, poly, 0.0, a1)
        end
        Geom.merge(parts)
      end

      # Rusuk X: pita (lollipop) dari boss ke tiap sudut. Lebar = diameter
      # lobus, sisi menyinggung lobus, ujung = setengah lingkaran lobus
      # yang sama dengan sudut flange (tanpa gap). Tebal A2 - A1.
      def ucf_ribs_mesh(p)
        a1 = p[:a1]
        a2 = p[:a2]
        br = p[:boss_r]
        jc = p[:j] / 2.0
        w2 = p[:corner_r]
        c = w2 * Math.sqrt(2.0)
        s = Math.sqrt([2.0 * br * br - c * c, 0.01].max)
        x0 = a1 - 0.4
        x1 = [a2, x0 + 0.2].max
        part = lambda do |sy, sz|
          p1 = [(-c + s) / 2.0, (c + s) / 2.0]
          p2 = [(c + s) / 2.0, (-c + s) / 2.0]
          poly = [p1, [jc - w2 / Math.sqrt(2.0), jc + w2 / Math.sqrt(2.0)]]
          (1..8).each do |k|
            a = (135.0 - 180.0 * k / 8.0) * Math::PI / 180.0
            poly << [jc + w2 * Math.cos(a), jc + w2 * Math.sin(a)]
          end
          poly << p2
          poly = poly.map { |y, z| [y * sy, z * sz] }
          plate_ring(jc * sy, jc * sz, p[:n] / 2.0, poly, x0, x1)
        end
        Geom.merge([part.call(1, 1), part.call(1, -1),
                    part.call(-1, 1), part.call(-1, -1)])
      end

      # Boss bulat: tabung boss_r dengan bore ro + 0,2 (0,2 mm di dalam
      # lubang flange supaya tidak ada bidang koinsiden).
      def ucf_boss_mesh(p, seg = 48)
        prof = (0...seg).map do |k|
          a = Geom::TAU * k / seg
          [p[:boss_r] * Math.cos(a), p[:boss_r] * Math.sin(a)]
        end
        Geom.loft_shell(prof, 0.0, 0.0,
                        [[0.5, p[:ro] + 0.2], [p[:a], p[:ro] + 0.2]])
      end

      # Inner ring UC asimetris: muka depan bearing rata dengan muka
      # mounting (x = 0), lebar B, pusat bola di x = S.
      def bearing_inner_ucf_mesh(p, seg = 48)
        prof = [[p[:ri], 0.0], [p[:r_ir], 0.0],
                [p[:r_ir], p[:b]], [p[:ri], p[:b]]]
        Geom.revolve(prof, seg, :x)
      end

      def set_screw_ucf_mesh(p)
        x_s = p[:b] - p[:screw_face]
        rh = p[:screw_d] / 2.0
        k = p[:screw_d] / 5.0
        r0 = p[:r_ir] - p[:screw_embed]
        r1 = p[:r_ir] + p[:screw_out]
        parts = []
        [90.0, 330.0].each do |ang|
          v, f = Geom.cylinder(rh, r0, r1, 12, :z)
          v = Geom.rot_x(v, ang - 90.0)
          v = Geom.move(v, x_s, 0.0, 0.0)
          parts << [v, f]
          v, f = Geom.cylinder(rh * 0.62, r1 - 0.8 * k, r1 + 0.2 * k, 6, :z)
          v = Geom.rot_x(v, ang - 90.0)
          v = Geom.move(v, x_s, 0.0, 0.0)
          parts << [v, f]
        end
        Geom.merge(parts)
      end

      def shaft_ucf_mesh(p)
        x0 = -[0.30 * p[:b], 10.0].max
        x1 = p[:b] + [0.30 * p[:b], 10.0].max
        Geom.cylinder(p[:ri], x0, x1, 40, :x)
      end

      def build_ucf(number, opts = {})
        p = params_ucf(number)
        with_bearing = opts[:bearing] != false
        with_shaft = opts[:shaft] == true

        verts = []
        polys = []
        groups = []
        add = lambda do |name, vf, color, dens|
          v, f = vf
          raise "mesh kosong: #{name}" if v.empty?
          start = verts.length
          verts.concat(v)
          f.each { |fc| polys << fc.map { |i| i + start } }
          groups << { :name => name, :start => start, :count => v.length,
                      :color => color, :density => dens }
        end

        add.call('flange', ucf_plate_mesh(p), Data::COLORS['base'],
                 Data::DENSITY[:housing])
        add.call('ribs', ucf_ribs_mesh(p), Data::COLORS['base'],
                 Data::DENSITY[:housing])
        add.call('boss', ucf_boss_mesh(p), Data::COLORS['dome'],
                 Data::DENSITY[:housing])
        if with_bearing
          vo, fo = bearing_outer_mesh(p)
          add.call('bearing_outer', [Geom.move(vo, p[:s], 0.0, 0.0), fo],
                   Data::COLORS['bearing_outer'], Data::DENSITY[:bearing])
          add.call('bearing_inner', bearing_inner_ucf_mesh(p),
                   Data::COLORS['bearing_inner'], Data::DENSITY[:bearing])
          vf, ff = bearing_fill_mesh(p)
          add.call('bearing_fill', [Geom.move(vf, p[:s], 0.0, 0.0), ff],
                   Data::COLORS['bearing_inner'], 1.0)
          add.call('screw', set_screw_ucf_mesh(p), Data::COLORS['screw'],
                   Data::DENSITY[:bearing])
        end
        if with_shaft
          add.call('shaft', shaft_ucf_mesh(p), Data::COLORS['shaft'],
                   Data::DENSITY[:shaft])
        end

        total_vol = 0.0
        total_mass = 0.0
        groups.each do |grp|
          base = grp[:start]
          sv = verts[base, grp[:count]]
          sf = []
          polys.each do |fc|
            next unless fc[0] >= base && fc[0] < base + grp[:count]
            sf << fc.map { |i| i - base }
          end
          vol = Geom.volume(sv, sf).abs
          grp[:volume] = vol
          grp[:mass] = vol / 1000.0 * grp[:density] / 1000.0
          total_vol += vol
          total_mass += grp[:mass]
        end

        {
          :number => number.to_i,
          :label => Data.label_ucf(number),
          :verts => verts, :polys => polys, :groups => groups,
          :volume => total_vol, :mass => total_mass,
          :params => p, :meta => Data.ucf(number),
          :opts => { :bearing => with_bearing, :shaft => with_shaft,
                     :nipple => false }
        }
      end

      # ================= UCFL (2-bolt flange) =================
      #
      # Profil flange: hull dari boss (r = L/2) dan dua kuping
      # (r = (H-J)/2 di y = +/-J/2), disambung garis singgung luar.
      # Pelat dipecah jadi satu cincin tengah (boss + sayap, dengan busur
      # kuping sisi DEKAT) dan dua annulus kuping (lubang baut N).
      # Rusuk: pita lollipop dari boss ke pad baut, tinggi A2.
      # Semua konstruktif, tanpa boolean.

      def circle_poly(cx, cz, r, seg = 48)
        (0...seg).map do |k|
          a = Geom::TAU * k / seg
          [cx + r * Math.cos(a), cz + r * Math.sin(a)]
        end
      end

      # Set screw UCFL: posisi diukur dari muka depan inner ring (x = B).
      # Ukuran mengikuti diameter shaft; face dibatasi supaya baut tidak
      # menabrak outer ring dan tidak menonjol melewati muka B.
      def ucfl_screw_spec(d, b, s, bc)
        sc = if d <= 20.0
               { :d => 5.0, :face => 4.0, :embed => 6.0, :out => 4.0 }
             elsif d <= 65.0
               { :d => 5.0, :face => 5.0, :embed => 6.0, :out => 4.0 }
             elsif d <= 90.0
               { :d => 10.0, :face => 10.0, :embed => 7.0, :out => 7.0 }
             else
               { :d => 12.0, :face => 12.0, :embed => 8.0, :out => 8.0 }
             end
        rh = sc[:d] / 2.0
        max_face = b - (s + bc / 2.0) - rh - 0.5
        max_face = 1.0 if max_face < 1.0
        sc[:face] = max_face if sc[:face] > max_face
        sc
      end

      def params_ucfl(number)
        u = Data.ucfl(number)
        ro = u[:bd].to_f / 2.0
        ri = u[:d].to_f / 2.0
        r_ir = ri + 0.30 * (ro - ri)
        r_or = ri + 0.62 * (ro - ri)
        r_b = u[:l].to_f / 2.0
        # boss 0,2 mm di dalam garis luar pelat supaya tidak ada
        # dinding silinder yang berimpit (z-fighting).
        boss_r = r_b - 0.2
        ear_r = (u[:h].to_f - u[:j].to_f) / 2.0
        pad_r = u[:n].to_f / 2.0 + 0.45 * (ear_r - u[:n].to_f / 2.0)
        sc = ucfl_screw_spec(u[:d].to_f, u[:b].to_f, u[:s].to_f,
                             u[:bc].to_f)
        sc[:embed] = [sc[:embed], r_ir - ri - 0.5].min
        {
          :type => :ucfl, :number => number.to_i, :d => u[:d].to_f,
          :h => 0.0,                    # offset Z mesh bearing
          :h_overall => u[:h].to_f, :l_height => u[:l].to_f,
          :a => u[:a].to_f, :j => u[:j].to_f, :n => u[:n].to_f,
          :a1 => u[:a1].to_f, :a2 => u[:a2].to_f, :a0 => u[:a0].to_f,
          :b => u[:b].to_f, :s => u[:s].to_f, :bolt => u[:bolt],
          :mass_catalog => u[:mass], :bd => u[:bd].to_f,
          :bc => u[:bc].to_f, :housing => u[:housing],
          :ro => ro, :ri => ri, :r_ir => r_ir, :r_or => r_or,
          :r_b => r_b, :boss_r => boss_r, :ear_r => ear_r,
          :pad_r => pad_r,
          :bead_h => [[0.35 * (u[:a2].to_f - u[:a1].to_f), 1.2].max, 3.5].min,
          :screw_d => sc[:d], :screw_face => sc[:face],
          :screw_embed => sc[:embed], :screw_out => sc[:out]
        }
      end

      # Poligon pelat tengah. Busur kuping yang dipakai adalah sisi
      # dekat boss (lewat local 0 untuk kuping kiri, local 180 untuk
      # kanan), jadi sisa kuping = annulus penuh dengan lubang baut.
      def ucfl_center_poly(r_b, r_e, d, seg = 16)
        beta = Math.asin([(r_b - r_e) / d, 0.999].min)
        pts = []
        (0..seg).each do |i|
          a = (Math::PI / 2.0 - beta) + 2.0 * beta * i / seg
          pts << [r_b * Math.cos(a), r_b * Math.sin(a)]
        end
        # kuping kiri: titik singgung atas (local 90+b) turun lewat 0
        pts << [-d - r_e * Math.sin(beta), r_e * Math.cos(beta)]
        (1..(2 * seg)).each do |i|
          a = (Math::PI / 2.0 + beta) - (Math::PI + 2.0 * beta) * i / (2 * seg)
          pts << [-d + r_e * Math.cos(a), r_e * Math.sin(a)]
        end
        (0..seg).each do |i|
          a = (3.0 * Math::PI / 2.0 - beta) + 2.0 * beta * i / seg
          pts << [r_b * Math.cos(a), r_b * Math.sin(a)]
        end
        # kuping kanan: dari bawah (local 270+b) turun lewat 180 ke atas
        pts << [d + r_e * Math.sin(beta), -r_e * Math.cos(beta)]
        (1..(2 * seg)).each do |i|
          a = (3.0 * Math::PI / 2.0 + beta) - (Math::PI + 2.0 * beta) * i / (2 * seg)
          pts << [d + r_e * Math.cos(a), r_e * Math.sin(a)]
        end
        pts
      end

      # Garis luar flange (hull boss + 2 kuping). Dipakai untuk uji
      # volume: pelat = hull - bore - 2 lubang baut.
      def ucfl_hull_poly(r_b, r_e, d, seg = 16)
        beta = Math.asin([(r_b - r_e) / d, 0.999].min)
        pts = []
        (0..seg).each do |i|
          a = (Math::PI / 2.0 - beta) + 2.0 * beta * i / seg
          pts << [r_b * Math.cos(a), r_b * Math.sin(a)]
        end
        # kuping kiri, busur LUAR (lewat 180)
        pts << [-d - r_e * Math.sin(beta), r_e * Math.cos(beta)]
        (1..(2 * seg)).each do |i|
          a = (Math::PI / 2.0 + beta) + (Math::PI - 2.0 * beta) * i / (2 * seg)
          pts << [-d + r_e * Math.cos(a), r_e * Math.sin(a)]
        end
        (0..seg).each do |i|
          a = (3.0 * Math::PI / 2.0 - beta) + 2.0 * beta * i / seg
          pts << [r_b * Math.cos(a), r_b * Math.sin(a)]
        end
        # kuping kanan, busur LUAR (lewat 0)
        pts << [d + r_e * Math.sin(beta), -r_e * Math.cos(beta)]
        (1..(2 * seg)).each do |i|
          a = (3.0 * Math::PI / 2.0 + beta) + (Math::PI - 2.0 * beta) * i / (2 * seg)
          pts << [d + r_e * Math.cos(a), r_e * Math.sin(a)]
        end
        pts
      end

      # Cincin antara dua poligon (keduanya star-shaped dari pusat).
      # Dipakai untuk rim: garis luar flange dikurangi hull dalam
      # (boss + pad baut).
      def ring_between(poly_in, poly_out, x0, x1, seg = 64)
        angs = (poly_in + poly_out).map { |y, z| Math.atan2(z, y) }
        seg.times { |k| angs << Geom::TAU * k / seg }
        angs = angs.map { |a| a < 0.0 ? a + Geom::TAU : a }.sort
        uniq = []
        angs.each do |a|
          uniq << a if uniq.empty? || (a - uniq[-1]).abs > 1.0e-9
        end
        if uniq.length > 1 &&
           (uniq.first + Geom::TAU - uniq.last).abs < 1.0e-9
          uniq.pop
        end
        m = uniq.length
        ri = []
        ro = []
        uniq.each do |a|
          dy = Math.cos(a)
          dz = Math.sin(a)
          ri << ray_r(poly_in, dy, dz)
          ro << ray_r(poly_out, dy, dz)
        end
        verts = []
        it = []
        ot = []
        ib = []
        ob = []
        m.times do |i|
          it << verts.length
          verts << [x0, ri[i] * Math.cos(uniq[i]), ri[i] * Math.sin(uniq[i])]
        end
        m.times do |i|
          ot << verts.length
          verts << [x0, ro[i] * Math.cos(uniq[i]), ro[i] * Math.sin(uniq[i])]
        end
        m.times do |i|
          ib << verts.length
          verts << [x1, ri[i] * Math.cos(uniq[i]), ri[i] * Math.sin(uniq[i])]
        end
        m.times do |i|
          ob << verts.length
          verts << [x1, ro[i] * Math.cos(uniq[i]), ro[i] * Math.sin(uniq[i])]
        end
        polys = []
        m.times do |i|
          j = (i + 1) % m
          polys << [it[i], ot[i], ot[j], it[j]]
          polys << [ib[j], ob[j], ob[i], ib[i]]
          polys << [ot[i], ob[i], ob[j], ot[j]]
          polys << [it[j], ib[j], ib[i], it[i]]
        end
        [verts, Geom.outward(verts, polys)]
      end

      def ray_r(poly, dy, dz)
        best = nil
        poly.length.times do |i|
          py, pz = poly[i]
          qy, qz = poly[(i + 1) % poly.length]
          ey = qy - py
          ez = qz - pz
          den = dy * ez - dz * ey
          next if den.abs < 1.0e-12
          t = (py * ez - pz * ey) / den
          u = (py * dz - pz * dy) / den
          next unless t > 1.0e-9 && u >= -1.0e-9 && u <= 1.0 + 1.0e-9
          best = t if best.nil? || t < best
        end
        raise 'ray_r: ray tidak kena poligon' if best.nil?
        best
      end

      # Pelat dasar. Tebalnya A1 - 0,4; sisanya ditutup pelat pocket
      # (di tengah) dan rim/pad (di tepi), jadi seluruh tebal flange A1.
      def ucfl_plate_mesh(p)
        t = p[:a1]
        d = p[:j] / 2.0
        parts = []
        parts << plate_ring(0.0, 0.0, p[:ro] + 0.8,
                            ucfl_center_poly(p[:r_b], p[:ear_r], d),
                            0.0, t, 64)
        [1.0, -1.0].each do |sgn|
          parts << plate_ring(sgn * d, 0.0, p[:n] / 2.0,
                              circle_poly(sgn * d, 0.0, p[:ear_r], 48),
                              0.0, t, 48)
        end
        Geom.merge(parts)
      end

      # Sayap coran: kerucut dari bibir flange (A1, di garis luar) naik
      # ke boss/pad (A2, di hull dalam). Jadi tidak ada ring terpisah -
      # muka sayap menyatu ke boss, dan garis kontur dalam di gambar
      # katalog = batas kantong (hull dalam).
      def ucfl_cone_mesh(p)
        inner = ucfl_hull_poly(p[:boss_r], p[:pad_r], p[:j] / 2.0)
        outer = ucfl_hull_poly(p[:r_b], p[:ear_r], p[:j] / 2.0)
        angs = (inner + outer).map { |y, z| Math.atan2(z, y) }
        angs = angs.map { |a| a < 0.0 ? a + Geom::TAU : a }.sort
        uniq = []
        angs.each { |a| uniq << a if uniq.empty? || (a - uniq[-1]).abs > 1.0e-9 }
        if uniq.length > 1 && (uniq.first + Geom::TAU - uniq.last).abs < 1.0e-9
          uniq.pop
        end
        m = uniq.length
        ri = uniq.map { |a| ray_r(inner, Math.cos(a), Math.sin(a)) }
        ro = uniq.map { |a| ray_r(outer, Math.cos(a), Math.sin(a)) }
        verts = []
        ob = []
        ot = []
        ib = []
        it = []
        m.times do |i|
          c = Math.cos(uniq[i])
          s = Math.sin(uniq[i])
          ob << verts.length
          verts << [p[:a1], ro[i] * c, ro[i] * s]
          ib << verts.length
          verts << [p[:a1] - 0.4, ri[i] * c, ri[i] * s]
          it << verts.length
          verts << [p[:a1] + p[:bead_h], ri[i] * c, ri[i] * s]
        end
        polys = []
        m.times do |i|
          j = (i + 1) % m
          next if (ro[i] - ri[i]).abs < 0.05 && (ro[j] - ri[j]).abs < 0.05
          polys << [ob[i], ob[j], ib[j], ib[i]]
          polys << [ob[i], it[i], it[j], ob[j]]
          polys << [ib[j], it[j], it[i], ib[i]]
        end
        [verts, Geom.outward(verts, polys)]
      end

      def ucfl_pads_mesh(p)
        x0 = p[:a1] - 0.4
        x1 = [p[:a2], x0 + 0.2].max
        parts = [1.0, -1.0].map do |sgn|
          plate_ring(sgn * p[:j] / 2.0, 0.0, p[:n] / 2.0,
                     circle_poly(sgn * p[:j] / 2.0, 0.0, p[:pad_r], 48),
                     x0, x1, 48)
        end
        Geom.merge(parts)
      end

      def ucfl_boss_mesh(p, seg = 48)
        prof = circle_poly(0.0, 0.0, p[:boss_r], seg)
        Geom.loft_shell(prof, 0.0, 0.0,
                        [[0.5, p[:ro] + 0.2], [p[:a2], p[:ro] + 0.2]])
      end

      def build_ucfl(number, opts = {})
        p = params_ucfl(number)
        with_bearing = opts[:bearing] != false
        with_shaft = opts[:shaft] == true

        verts = []
        polys = []
        groups = []
        add = lambda do |name, vf, color, dens, extra = {}|
          v, f = vf
          raise "mesh kosong: #{name}" if v.empty?
          start = verts.length
          verts.concat(v)
          f.each { |fc| polys << fc.map { |i| i + start } }
          groups << { :name => name, :start => start, :count => v.length,
                      :color => color, :density => dens }.merge(extra)
        end

        hv, hf, = UcflShell.build(p, :fillet => opts[:fillet] != false,
                                     :bead => opts[:bead] != false)
        add.call('housing', [hv, hf], Data::COLORS['base'],
                 Data::DENSITY[:housing], :soft_edges => true)
        if with_bearing
          vo, fo = bearing_outer_mesh(p)
          add.call('bearing_outer', [Geom.move(vo, p[:s], 0.0, 0.0), fo],
                   Data::COLORS['bearing_outer'], Data::DENSITY[:bearing])
          add.call('bearing_inner', bearing_inner_ucf_mesh(p),
                   Data::COLORS['bearing_inner'], Data::DENSITY[:bearing])
          vf, ff = bearing_fill_mesh(p)
          add.call('bearing_fill', [Geom.move(vf, p[:s], 0.0, 0.0), ff],
                   Data::COLORS['bearing_inner'], 1.0)
          add.call('screw', set_screw_ucf_mesh(p), Data::COLORS['screw'],
                   Data::DENSITY[:bearing])
        end
        if with_shaft
          add.call('shaft', shaft_ucf_mesh(p), Data::COLORS['shaft'],
                   Data::DENSITY[:shaft])
        end

        total_vol = 0.0
        total_mass = 0.0
        groups.each do |grp|
          base = grp[:start]
          sv = verts[base, grp[:count]]
          sf = []
          polys.each do |fc|
            next unless fc[0] >= base && fc[0] < base + grp[:count]
            sf << fc.map { |i| i - base }
          end
          vol = Geom.volume(sv, sf).abs
          grp[:volume] = vol
          grp[:mass] = vol / 1000.0 * grp[:density] / 1000.0
          total_vol += vol
          total_mass += grp[:mass]
        end

        {
          :number => number.to_i,
          :label => Data.label_ucfl(number),
          :verts => verts, :polys => polys, :groups => groups,
          :volume => total_vol, :mass => total_mass,
          :params => p, :meta => Data.ucfl(number),
          :opts => { :bearing => with_bearing, :shaft => with_shaft,
                     :nipple => false }
        }
      end
    end
  end
end















