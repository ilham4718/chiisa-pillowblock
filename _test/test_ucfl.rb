# encoding: UTF-8
# Uji headless UCFL (2-bolt flange) tanpa API SketchUp.
$LOAD_PATH.unshift(File.expand_path('../chiisa_pillowblock', __dir__))
require 'data'
require 'geom'
require 'builder'

D = Chiisa::PillowBlock::Data
B = Chiisa::PillowBlock::Builder
G = Chiisa::PillowBlock::Geom
S = Chiisa::PillowBlock::UcflShell

$pass = 0
$fail = 0

def ok(name, cond, detail = '')
  if cond
    $pass += 1
    puts format('  ok   %-48s %s', name, detail)
  else
    $fail += 1
    puts format('  FAIL %-48s %s', name, detail)
  end
end

def poly_area(pts)
  a = 0.0
  pts.each_with_index do |q, i|
    r = pts[(i + 1) % pts.length]
    a += q[0] * r[1] - r[0] * q[1]
  end
  a.abs / 2.0
end

def directed_once?(polys)
  count = Hash.new(0)
  polys.each do |fc|
    fc.length.times do |i|
      a = fc[i]
      b = fc[(i + 1) % fc.length]
      next if a == b
      count[[a, b]] += 1
    end
  end
  count.all? { |_e, c| c == 1 }
end

def min_edge(polys, verts)
  best = 1.0e30
  polys.each do |fc|
    fc.length.times do |i|
      a = verts[fc[i]]
      b = verts[fc[(i + 1) % fc.length]]
      d = Math.hypot(Math.hypot(a[0] - b[0], a[1] - b[1]), a[2] - b[2])
      best = d if d < best
    end
  end
  best
end

def min_tri_area(polys, verts)
  best = 1.0e30
  polys.each do |fc|
    (1...(fc.length - 1)).each do |k|
      a = verts[fc[0]]
      b = verts[fc[k]]
      c = verts[fc[k + 1]]
      u = [b[0] - a[0], b[1] - a[1], b[2] - a[2]]
      v = [c[0] - a[0], c[1] - a[1], c[2] - a[2]]
      cx = u[1] * v[2] - u[2] * v[1]
      cy = u[2] * v[0] - u[0] * v[2]
      cz = u[0] * v[1] - u[1] * v[0]
      ar = Math.sqrt(cx * cx + cy * cy + cz * cz) / 2.0
      best = ar if ar < best
    end
  end
  best
end

def group_faces(data, grp)
  base = grp[:start]
  out = []
  data[:polys].each do |fc|
    next unless fc[0] >= base && fc[0] < base + grp[:count]
    out << fc.map { |i| i - base }
  end
  out
end

EXPECT = [201, 202, 203, 204, 205, 206, 207, 208, 209, 210, 211, 212,
          213, 214, 215, 216, 217, 218,
          305, 306, 307, 308, 309, 310, 311, 312, 313, 314, 315, 316,
          317, 318, 319, 320, 322, 324].freeze

puts '== tabel UCFL =='
ok('36 unit UCFL', D::UCFL_UNITS.length == 36, D::UCFL_UNITS.length.to_s)
ok('daftar unit cocok', D.ucfl_numbers == EXPECT)
ok('321 memang tidak ada', !D::UCFL_UNITS.key?(321))
ok('versi 0.13.0', D::VERSION == '0.13.0', D::VERSION)
ok('label UCFL205', D.label_ucfl(205) == 'UCFL205')
ok('baut M42 dikenal', D::BOLT_D['M42'] == 42)

puts "\n== parametrik & assert =="
EXPECT.each do |num|
  p = B.params_ucfl(num)
  ratio = (p[:r_b] - p[:ear_r]) / (p[:j] / 2.0)
  checks = [
    ratio > 0.0 && ratio < 1.0,
    p[:j] / 2.0 - p[:n] / 2.0 - p[:r_b] >= 4.0,
    p[:ear_r] - p[:n] / 2.0 >= 5.0,
    # UCFL315 memang dinding tipis (D 160 di L 165): 2.3 mm.
    p[:r_b] - (p[:ro] + 0.2) >= 2.0,
    p[:a2] > p[:a1]
  ]
  ok("assert UCFL#{num}", checks.all?, checks.inspect)
end

puts "\n== builder UCFL ==="
EXPECT.each do |num|
  u = D::UCFL_UNITS[num]
  begin
    d = B.build_ucfl(num)
    lo, hi = B.bbox(d)
    xlen = hi[0] - lo[0]
    ylen = hi[1] - lo[1]
    zlen = hi[2] - lo[2]
    bad = []
    bad << format('x %.1f', xlen) unless (xlen - u[:b].to_f).abs < 0.02
    bad << format('x0 %.1f', lo[0]) unless lo[0].abs < 0.01
    bad << format('y %.1f', ylen) unless (ylen - u[:h].to_f).abs < 0.02
    bad << format('z %.1f', zlen) unless (zlen - u[:l].to_f).abs < 0.02
    d[:groups].each do |g|
      sf = group_faces(d, g)
      bad << "#{g[:name]} open #{G.open_edges(sf).length}" unless
        G.open_edges(sf).empty?
      bad << "#{g[:name]} winding" unless directed_once?(sf)
      bad << "#{g[:name]} vol" unless g[:volume] > 1.0
    end
    err = (d[:mass] - u[:mass]) / u[:mass] * 100.0
    bad << format('massa %+.1f%%', err) if err.abs > 30.0
    ok("build UCFL#{num}", bad.empty?, bad.join(' '))
    puts format('       %-8s %6.1f x %6.1f x %6.1f  %2d grp %5d face  %5.2f kg (%+.1f%%)',
                d[:label], xlen, ylen, zlen, d[:groups].length,
                d[:polys].length, d[:mass], err)
  rescue StandardError => e
    ok("build UCFL#{num}", false, "#{e.class}: #{e.message}")
  end
end

puts "\n== housing satu shell (M1, tanpa fillet) =="
EXPECT.each do |num|
  p = B.params_ucfl(num)
  d = B.build_ucfl(num, :bearing => false, :fillet => false, :bead => false)
  bad = []
  bad << "grup #{d[:groups].length}" unless d[:groups].length == 1
  g = d[:groups][0]
  sf = group_faces(d, g)
  verts = d[:verts][0, g[:count]]
  op = G.open_edges(sf)
  bad << "open #{op.length}" unless op.empty?
  bad << 'winding' unless directed_once?(sf)
  # Euler untuk genus 3: V - E + F = -4
  ecount = sf.sum { |fc| fc.length } / 2
  euler = verts.length - ecount + sf.length
  bad << "euler #{euler}" unless euler == -4
  # Volume: sayap * A1 + boss annulus * A2
  hull = B.ucfl_hull_poly(p[:r_b], p[:ear_r], p[:j] / 2.0)
  wing_area = poly_area(hull) - 2.0 * Math::PI * (p[:n] / 2.0)**2 -
              Math::PI * p[:r_b]**2
  boss_area = Math::PI * (p[:r_b]**2 - (p[:ro] + 0.2)**2)
  va = wing_area * p[:a1] + boss_area * p[:a2]
  err = (g[:volume] - va) / va * 100.0
  bad << format('vol %+.2f%%', err) if err.abs > 0.5
  bad << format('edge %.3f', min_edge(sf, verts)) if min_edge(sf, verts) < 0.05
  bad << format('area %.4f', min_tri_area(sf, verts)) if
    min_tri_area(sf, verts) < 0.01
  ok("shell UCFL#{num}", bad.empty?,
     format('%s vol %+.3f%%', bad.join(' '), err))
end

puts "\n== housing + fillet boss =="
EXPECT.each do |num|
  d = B.build_ucfl(num, :bearing => false)
  g = d[:groups][0]
  sf = group_faces(d, g)
  verts = d[:verts][0, g[:count]]
  op = G.open_edges(sf)
  ecount = sf.sum { |fc| fc.length } / 2
  euler = verts.length - ecount + sf.length
  bad = []
  bad << "open #{op.length}" unless op.empty?
  bad << 'winding' unless directed_once?(sf)
  bad << "euler #{euler}" unless euler == -4
  bad << format('edge %.3f', min_edge(sf, verts)) if min_edge(sf, verts) < 0.05
  bad << format('area %.4f', min_tri_area(sf, verts)) if
    min_tri_area(sf, verts) < 0.01
  ok("fillet UCFL#{num}", bad.empty?, bad.join(' '))
end

puts "\n== bead tepi =="
EXPECT.each do |num|
  p = B.params_ucfl(num)
  don = B.build_ucfl(num, :bearing => false)
  doff = B.build_ucfl(num, :bearing => false, :bead => false)
  g = don[:groups][0]
  bad = []
  bad << 'volume tidak naik' unless g[:volume] > doff[:groups][0][:volume]
  # puncak bead di sumbu kuping kanan (di luar boss, jadi bukan fillet)
  crest = don[:verts][0, g[:count]]
             .select { |v| v[2].abs < 0.02 && v[1] > p[:j] / 2.0 + 0.5 }
             .map { |v| v[0] }.max
  hb = 0.45 * (p[:a2] - p[:a1])
  hb = 0.6 if hb < 0.6
  hb = 2.2 if hb > 2.2
  unless crest && (crest - (p[:a1] + hb)).abs < 0.01
    bad << format('crest %s', crest.inspect)
  end
  dv = g[:volume] - doff[:groups][0][:volume]
  bad << format('dV %.1f', dv) unless dv > 5.0
  ok("bead UCFL#{num}", bad.empty?,
     format('bead %.2f mm, dV %.0f mm3', crest ? crest - p[:a1] : 0.0, dv))
end

puts "\n== geometri & set screw =="
EXPECT.each do |num|
  p = B.params_ucfl(num)
  rh = p[:screw_d] / 2.0
  clear = (p[:b] - p[:screw_face] - rh) - (p[:s] + p[:bc] / 2.0)
  ok("screw UCFL#{num} lepas outer ring", clear > 0.1,
     format('%.2f mm  M%d', clear, p[:screw_d]))
end
ok('boss lebih besar dari bore', EXPECT.all? do |n|
  p = B.params_ucfl(n)
  p[:r_b] > p[:ro] + 0.6
end)
ok('screw tidak menembus bore', EXPECT.all? do |n|
  p = B.params_ucfl(n)
  p[:r_ir] - p[:screw_embed] > p[:ri]
end)
ok('kuping tidak lebih besar dari tinggi flange', EXPECT.all? do |n|
  p = B.params_ucfl(n)
  p[:ear_r] < p[:r_b] + 1.0e-6
end)

puts "\n== housing saja =="
d = B.build_ucfl(205, :bearing => false)
ok('housing UCFL 1 grup', d[:groups].length == 1,
   d[:groups].map { |g| g[:name] }.inspect)
ok('housing lebih ringan', d[:mass] < B.build_ucfl(205)[:mass])
d = B.build_ucfl(205, :shaft => true)
ok('+shaft 6 grup', d[:groups].length == 6)

puts "\nRINGKASAN: #{$pass} lulus, #{$fail} gagal"
exit($fail.zero? ? 0 : 1)
