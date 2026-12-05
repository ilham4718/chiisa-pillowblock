# encoding: UTF-8
$LOAD_PATH.unshift(File.expand_path('../chiisa_pillowblock', __dir__))
require 'data'
require 'geom'
require 'builder'
B = Chiisa::PillowBlock::Builder
G = Chiisa::PillowBlock::Geom
p = B.params(201)
a = p[:a] / 2.0; hl = p[:l] / 2.0; yp = p[:y_pad]
nw = p[:n] / 2.0; nl = p[:n1] / 2.0; jc = p[:j] / 2.0
yb = [-hl]
[-jc, jc].each { |c| yb.concat([c - nl, c - nl + nw, c + nl - nw, c + nl]) }
yb.concat([-yp, yp])
yb = yb.uniq.sort
puts "yb=#{yb.inspect}"
rows = yb.length - 1
kind = Array.new(rows)
cy = Array.new(rows)
rows.times do |r|
  y0 = yb[r]; y1 = yb[r + 1]
  [-jc, jc].each do |c|
    next unless y0 >= c - nl - 1e-6 && y1 <= c + nl + 1e-6
    if (y0 - (c - nl)).abs < 1e-6
      kind[r] = :lowcap; cy[r] = c - nl + nw
    elsif (y1 - (c + nl)).abs < 1e-6
      kind[r] = :highcap; cy[r] = c + nl - nw
    else
      kind[r] = :straight
    end
  end
end
rows.times { |r| puts format('  row %2d  %8.2f..%8.2f  %s', r, yb[r], yb[r + 1], kind[r].inspect) }
v, f = B.plate_mesh(p)
puts "verts=#{v.length} faces=#{f.length} open=#{G.open_edges(f).length} vol=#{G.volume(v, f).abs.round(1)}"
