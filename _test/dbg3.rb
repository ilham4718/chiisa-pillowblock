# encoding: UTF-8
$LOAD_PATH.unshift(File.expand_path('../chiisa_pillowblock', __dir__))
require 'data'
require 'geom'
require 'builder'
B = Chiisa::PillowBlock::Builder
d = B.build(205, :nipple => false)
v = d[:verts]
def inside?(poly, y, z)
  c = false
  n = poly.length
  n.times do |i|
    y1, z1 = poly[i]
    y2, z2 = poly[(i + 1) % n]
    if (z1 > z) != (z2 > z)
      yint = y1 + (z - z1) * (y2 - y1) / (z2 - z1)
      c = !c if y < yint
    end
  end
  c
end
pts = [[-33.8, 8.0], [-33.5, 8.0], [-33.0, 8.0], [-32.0, 8.0], [-33.8, 6.0],
       [-33.5, 6.0], [-33.0, 6.0]]
pts.each do |y, z|
  hits = []
  d[:polys].each do |fc|
    p2 = fc.map { |i| [v[i][1], v[i][2]] }
    next unless inside?(p2, y, z)
    xs = fc.map { |i| v[i][0] }
    hits << format('%.2f..%.2f', xs.min, xs.max)
  end
  puts format('(%.1f, %.1f) -> %d face: %s', y, z, hits.length,
              hits.first(4).join(' '))
end
