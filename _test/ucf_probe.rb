# encoding: UTF-8
$LOAD_PATH.unshift(File.expand_path('../chiisa_pillowblock', __dir__))
require 'data'
require 'geom'
require 'builder'
B = Chiisa::PillowBlock::Builder
G = Chiisa::PillowBlock::Geom
[201, 205, 214, 305, 314].each do |n|
  d = B.build_ucf(n, :shaft => true)
  lo, hi = B.bbox(d)
  puts format('UCF%d  bbox %.1f x %.1f x %.1f  %d grup  %d face  %.2f kg (kat %.2f)',
              n, hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2],
              d[:groups].length, d[:polys].length, d[:mass], d[:meta][:mass])
  d[:groups].each do |g|
    base = g[:start]
    sf = []
    d[:polys].each do |fc|
      next unless fc[0] >= base && fc[0] < base + g[:count]
      sf << fc.map { |i| i - base }
    end
    op = G.open_edges(sf)
    puts format('   %-14s %10.1f mm3  open %d', g[:name], g[:volume], op.length)
  end
end
