# encoding: UTF-8
# Ekspor mesh ke OBJ (satu grup per bagian) untuk pratinjau.
$LOAD_PATH.unshift(File.expand_path('../chiisa_pillowblock', __dir__))
require 'data'
require 'geom'
require 'builder'
require 'fileutils'

B = Chiisa::PillowBlock::Builder
num = (ARGV[0] || '205').to_i
opts = { :shaft => ARGV[1] == 'shaft', :nipple => true }
d = B.build(num, opts)
dir = File.expand_path('out', __dir__)
FileUtils.mkdir_p(dir)
path = File.join(dir, "ucp#{num}.obj")
File.open(path, 'w') do |f|
  f.puts "# Chiisa Pillow Block #{d[:label]}"
  d[:verts].each { |v| f.puts format('v %.4f %.4f %.4f', v[0], v[1], v[2]) }
  d[:groups].each do |g|
    f.puts "g #{g[:name]}"
    base = g[:start]
    d[:polys].each do |fc|
      next unless fc[0] >= base && fc[0] < base + g[:count]
      f.puts 'f ' + fc.map { |i| i + 1 }.join(' ')
    end
  end
end
puts "#{path}  #{d[:polys].length} face  #{d[:mass].round(3)} kg"
