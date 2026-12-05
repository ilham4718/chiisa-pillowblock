# encoding: UTF-8
# Uji headless UCF (4-bolt flange) tanpa API SketchUp.
$LOAD_PATH.unshift(File.expand_path('../chiisa_pillowblock', __dir__))
require 'data'
require 'geom'
require 'builder'

D = Chiisa::PillowBlock::Data
B = Chiisa::PillowBlock::Builder
G = Chiisa::PillowBlock::Geom

$pass = 0
$fail = 0

def ok(name, cond, detail = '')
  if cond
    $pass += 1
    puts format('  ok   %-46s %s', name, detail)
  else
    $fail += 1
    puts format('  FAIL %-46s %s', name, detail)
  end
end

EXPECT = [201, 202, 203, 204, 205, 206, 207, 208, 209, 210, 211, 212,
          213, 214, 215, 305, 306, 307, 308, 309, 310, 311, 312, 313, 314].freeze

puts '== tabel UCF =='
ok('25 unit UCF', D::UCF_UNITS.length == 25, D::UCF_UNITS.length.to_s)
ok('daftar unit cocok', D.ucf_numbers == EXPECT)

puts "\n== builder UCF =="
EXPECT.each do |num|
  u = D::UCF_UNITS[num]
  begin
    d = B.build_ucf(num)
    lo, hi = B.bbox(d)
    xlen = hi[0] - lo[0]
    ylen = hi[1] - lo[1]
    zlen = hi[2] - lo[2]
    bad = []
    bad << format('x %.1f', xlen) unless (xlen - u[:b].to_f).abs < 0.02
    bad << format('x0 %.1f', lo[0]) unless lo[0].abs < 0.01
    bad << format('y %.1f', ylen) unless (ylen - u[:l].to_f).abs < 0.02
    bad << format('z %.1f', zlen) unless (zlen - u[:l].to_f).abs < 0.02
    d[:groups].each do |g|
      base = g[:start]
      sf = []
      d[:polys].each do |fc|
        next unless fc[0] >= base && fc[0] < base + g[:count]
        sf << fc.map { |i| i - base }
      end
      op = G.open_edges(sf)
      bad << "#{g[:name]} open #{op.length}" unless op.empty?
      bad << "#{g[:name]} vol" unless g[:volume] > 1.0
    end
    err = (d[:mass] - u[:mass]) / u[:mass] * 100.0
    bad << format('massa %+.1f%%', err) if err.abs > 70.0
    ok("build UCF#{num}", bad.empty?, bad.join(' '))
    puts format('       %-8s %6.1f x %6.1f x %6.1f  %2d grp %5d face  %5.2f kg (%+.1f%%)',
                d[:label], xlen, ylen, zlen, d[:groups].length,
                d[:polys].length, d[:mass], err)
  rescue StandardError => e
    ok("build UCF#{num}", false, "#{e.class}: #{e.message}")
  end
end

puts "\n== volume flange & boss =="
EXPECT.each do |num|
  p = B.params_ucf(num)
  d = B.build_ucf(num)
  g = d[:groups].find { |q| q[:name] == 'flange' }
  plate = d[:verts][g[:start], g[:count]]
  vpl = G.volume(plate, d[:polys].select do |fc|
    fc[0] >= g[:start] && fc[0] < g[:start] + g[:count]
  end.map { |fc| fc.map { |i| i - g[:start] } }).abs
  b = p[:pad_in]
  h = p[:l] / 2.0
  rr = p[:corner_r]
  va = p[:a1] * (p[:l]**2 - Math::PI * p[:n]**2 -
                 Math::PI * (p[:ro] + 0.8)**2 -
                 4.0 * (1.0 - Math::PI / 4.0) * rr**2)
  w2 = p[:corner_r]
  cc = w2 * Math.sqrt(2.0)
  ss = Math.sqrt([2.0 * p[:boss_r]**2 - cc * cc, 0.01].max)
  jc = p[:j] / 2.0
  poly = [[(-cc + ss) / 2.0, (cc + ss) / 2.0],
          [jc - w2 / Math.sqrt(2.0), jc + w2 / Math.sqrt(2.0)]]
  (1..8).each do |k|
    a = (135.0 - 180.0 * k / 8.0) * Math::PI / 180.0
    poly << [jc + w2 * Math.cos(a), jc + w2 * Math.sin(a)]
  end
  poly << [(cc + ss) / 2.0, (-cc + ss) / 2.0]
  ak = 0.0
  poly.length.times do |i|
    y1, z1 = poly[i]
    y2, z2 = poly[(i + 1) % poly.length]
    ak += y1 * z2 - y2 * z1
  end
  ak = ak.abs / 2.0
  vr = (p[:a2] - p[:a1] + 0.4) * (4.0 * ak - Math::PI * p[:n]**2)
  dev = (vpl - va) / va * 100.0
  gr = d[:groups].find { |q| q[:name] == 'ribs' }
  vrib = gr[:volume]
  devr = (vrib - vr) / vr * 100.0
  gb = d[:groups].find { |q| q[:name] == 'boss' }
  vb = gb[:volume]
  vba = Math::PI * (p[:boss_r]**2 - (p[:ro] + 0.2)**2) * (p[:a] - 0.5)
  devb = (vb - vba) / vba * 100.0
  ok("flange UCF#{num} volume",
     dev.abs < 3.0 && devr.abs < 4.0 && devb.abs < 5.0,
     format('%+.1f%% / rib %+.1f%% / boss %+.1f%%', dev, devr, devb))
end

puts "\n== set screw & boss =="
EXPECT.each do |num|
  p = B.params_ucf(num)
  rh = p[:screw_d] / 2.0
  clear = (p[:b] - p[:screw_face] - rh) - (p[:s] + p[:bc] / 2.0)
  ok("screw UCF#{num} lepas fill", clear > 0.1,
     format('%.2f mm  M%d', clear, p[:screw_d]))
end
ok('boss lebih besar dari bore', EXPECT.all? do |n|
  p = B.params_ucf(n)
  p[:boss_r] > p[:ro] + 0.6
end)
ok('lebar rusuk = L - J', EXPECT.all? do |n|
  p = B.params_ucf(n)
  (2.0 * p[:corner_r] - (p[:l] - p[:j])).abs < 0.01
end)
ok('boss tidak kena lubang baut', EXPECT.all? do |n|
  p = B.params_ucf(n)
  p[:boss_r] < p[:j] / Math.sqrt(2.0) - p[:n] / 2.0
end)
ok('screw tidak menembus bore', EXPECT.all? do |n|
  p = B.params_ucf(n)
  p[:r_ir] - p[:screw_embed] > p[:ri]
end)

puts "\n== housing saja =="
d = B.build_ucf(205, :bearing => false)
ok('housing UCF 3 grup', d[:groups].length == 3,
   d[:groups].map { |g| g[:name] }.inspect)
ok('housing lebih ringan', d[:mass] < B.build_ucf(205)[:mass])

puts "\nRINGKASAN: #{$pass} lulus, #{$fail} gagal"
exit($fail.zero? ? 0 : 1)




