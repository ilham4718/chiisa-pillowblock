# encoding: UTF-8
$LOAD_PATH.unshift(File.expand_path('../chiisa_pillowblock', __dir__))
require 'data'
require 'geom'
require 'builder'
B = Chiisa::PillowBlock::Builder
[201, 205].each do |n|
  p = B.params(n)
  d = B.build(n, :nipple => false)
  puts format('UCP%d A=%.1f L=%.1f h1=%.1f hm=%.1f yd=%.1f r2=%.1f depth=%.1f',
              n, p[:a], p[:l], p[:h1], p[:h_mid], p[:y_pad], p[:r2],
              p[:depth])
  d[:groups].each do |g|
    puts format('   %-14s %10.1f mm3  %6.3f kg', g[:name], g[:volume], g[:mass])
  end
  puts format('   total %.3f kg (katalog %.2f)', d[:mass], d[:meta][:mass])
end
