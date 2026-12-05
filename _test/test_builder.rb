# encoding: UTF-8
# Uji headless tabel + builder (tanpa API SketchUp).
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

puts '== tabel =='
ok('27 unit UCP201..328', D::UNITS.length == 27, D::UNITS.length.to_s)
ok('daftar unit lengkap',
   D.numbers == (201..218).to_a + [317, 318, 319, 320, 321, 322, 324, 326, 328])
D.numbers.each do |num|
  u = D::UNITS[num]
  p = B.params(num)
  errs = []
  errs << 'H2<=H' unless u[:h2] > u[:h]
  errs << 'D>=2H2' unless p[:ro] * 2 < u[:h2]
  errs << 'wall<4' unless p[:r2] - p[:rc] >= 4.0
  errs << 'slot keluar alas' unless u[:j] / 2.0 + u[:n1] / 2.0 < u[:l] / 2.0
  errs << 'slot keluar lebar' unless u[:n1] < u[:a] - 4
  errs << 'pad negatif' unless p[:y_pad] < u[:j] / 2.0 - u[:n] / 2.0
  errs << 'bore bawah alas' unless u[:h] - p[:rs] > p[:h_mid]
  errs << 'dome bawah' unless p[:z_dome] < u[:h] - p[:rc]
  ok("data UCP#{num}", errs.empty?, errs.join(', '))
end

puts "\n== builder =="
D.numbers.each do |num|
  u = D::UNITS[num]
  begin
    d = B.build(num, :shaft => true, :nipple => false)
    dh = B.build(num, :nipple => false)
    lo = [1.0e12, 1.0e12, 1.0e12]
    hi = [-1.0e12, -1.0e12, -1.0e12]
    dh[:groups].each do |g|
      next unless %w[base dome].include?(g[:name])
      gl, gh = G.bbox(dh[:verts][g[:start], g[:count]])
      3.times do |k|
        lo[k] = gl[k] if gl[k] < lo[k]
        hi[k] = gh[k] if gh[k] > hi[k]
      end
    end
    xlen = hi[0] - lo[0]
    ylen = hi[1] - lo[1]
    zlen = hi[2] - lo[2]
    bad = []
    unless (xlen - u[:a].to_f).abs < 0.01
      bad << format('x %.1f', xlen)
    end
    bad << format('y %.1f', ylen) unless (ylen - u[:l].to_f).abs < 0.01
    bad << format('z %.1f', zlen) unless (zlen - u[:h2].to_f).abs < 0.01
    bad << format('z0 %.1f', lo[2]) unless lo[2].abs < 0.01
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
    err = (dh[:mass] - u[:mass]) / u[:mass] * 100.0
    bad << format('massa %+.1f%%', err) if err.abs > 30.0
    ok("build UCP#{num}", bad.empty?, bad.join(' '))
    puts format('       %-8s %6.1f x %6.1f x %6.1f  %2d grp %5d face  %5.2f kg (%+.1f%%)',
                dh[:label], xlen, ylen, zlen, dh[:groups].length,
                dh[:polys].length, dh[:mass], err)
  rescue StandardError => e
    ok("build UCP#{num}", false, "#{e.class}: #{e.message}")
  end
end

puts "\n== mode tanpa bearing =="
d = B.build(205, :bearing => false, :nipple => false)
ok('housing saja 2 grup', d[:groups].length == 2,
   d[:groups].map { |g| g[:name] }.inspect)
ok('housing saja lebih ringan', d[:mass] < B.build(205)[:mass])

puts "\n== set screw =="
D.numbers.each do |num|
  p = B.params(num)
  rh = p[:screw_d] / 2.0
  clear = (-p[:bc] / 2.0) - (p[:x_screw] + rh)
  ok("screw UCP#{num} lepas ring pengisi", clear > 0.2,
     format('%.2f mm  M%d', clear, p[:screw_d]))
end
ok('UCP201-204 digeser ke 4 mm',
   (201..204).all? { |n| B.params(n)[:x_screw] == -D::UNITS[n][:b] / 2.0 + 4.0 })
ok('UCP205-213 tetap 5 mm',
   (205..213).all? { |n| B.params(n)[:x_screw] == -D::UNITS[n][:b] / 2.0 + 5.0 })
ok('UCP214-217 pakai 12 mm',
   (214..217).all? { |n| B.params(n)[:x_screw] == -D::UNITS[n][:b] / 2.0 + 12.0 })
ok('UCP214-217 M12', (214..217).all? { |n| B.params(n)[:screw_d] == 12.0 })
ok('screw tidak menembus bore',
   D.numbers.all? { |n| q = B.params(n); q[:r_ir] - q[:screw_embed] > q[:ri] })
ok('M16 317-319',
   (317..319).all? { |n| B.params(n)[:screw_d] == 16.0 })
ok('M18 320-324',
   [320, 321, 322, 324].all? { |n| B.params(n)[:screw_d] == 18.0 })
ok('M20 326-328', [326, 328].all? { |n| B.params(n)[:screw_d] == 20.0 })

puts "\nRINGKASAN: #{$pass} lulus, #{$fail} gagal"
exit($fail.zero? ? 0 : 1)







