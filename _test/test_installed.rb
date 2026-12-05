# encoding: UTF-8
# Uji berkas yang SUDAH terpasang di folder Plugins SketchUp 2020.
$LOAD_PATH.unshift(File.join(__dir__, 'stub_lib'))
require 'sketchup'

PLUGINS = File.join(ENV['APPDATA'], 'SketchUp', 'SketchUp 2020', 'SketchUp',
                    'Plugins', 'chiisa_pillowblock')
require File.join(PLUGINS, 'main')

ok = 0
bad = 0
res = Chiisa::PillowBlock.generate(205)
cdef = Sketchup.active_model.definitions['UCP205']
resf = Chiisa::PillowBlock.generate_ucf(205)
fdef = Sketchup.active_model.definitions['UCF205']
resl = Chiisa::PillowBlock.generate_ucfl(205)
ldef = Sketchup.active_model.definitions['UCFL205']
checks = [
  ['generate ok', res.is_a?(Hash) && res[:ok]],
  ['definisi ada', !cdef.nil?],
  ['7 grup', cdef && cdef.entities.groups.length == 7],
  ['d 25', cdef.get_attribute('chiisa_pillowblock', 'shaft_d_mm') == 25],
  ['J 105', cdef.get_attribute('chiisa_pillowblock', 'bolt_spacing_j_mm') == 105],
  ['versi 0.13.0', cdef.get_attribute('chiisa_pillowblock', 'version') == '0.13.0'],
  ['UCF generate', resf.is_a?(Hash) && resf[:ok]],
  ['UCF definisi', !fdef.nil?],
  ['UCF 7 grup', fdef && fdef.entities.groups.length == 7],
  ['UCF tipe', fdef && fdef.get_attribute('chiisa_pillowblock', 'type') == 'ucf'],
  ['UCF flange 95', fdef &&
    fdef.get_attribute('chiisa_pillowblock', 'flange_l_mm') == 95],
  ['UCFL generate', resl.is_a?(Hash) && resl[:ok]],
  ['UCFL definisi', !ldef.nil?],
  ['UCFL 5 grup', ldef && ldef.entities.groups.length == 5],
  ['UCFL tipe', ldef && ldef.get_attribute('chiisa_pillowblock', 'type') == 'ucfl'],
  ['UCFL H 130', ldef &&
    ldef.get_attribute('chiisa_pillowblock', 'flange_length_h_mm') == 130],
  ['UCFL boss 68', ldef &&
    ldef.get_attribute('chiisa_pillowblock', 'boss_dia_mm') == 68]
]
checks.each do |name, cond|
  puts format('  %s %s', cond ? 'ok  ' : 'FAIL', name)
  cond ? ok += 1 : bad += 1
end
puts "RINGKASAN: #{ok} lulus, #{bad} gagal"
exit(bad.zero? ? 0 : 1)





















