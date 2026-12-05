# encoding: UTF-8
# Uji headless main.rb + dialog + stub SketchUp.
$LOAD_PATH.unshift(File.join(__dir__, 'stub_lib'))
require 'sketchup'

SRC = File.expand_path('../chiisa_pillowblock', __dir__)
require File.join(SRC, 'main')

PB = Chiisa::PillowBlock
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

model = Sketchup.active_model
A = 'chiisa_pillowblock'

puts '== generate UCP205 =='
res = PB.generate(205)
ok('generate mengembalikan hasil', res.is_a?(Hash) && res[:ok])
ok('operasi di-commit', model.ops.include?([:commit]))
ok('tidak ada abort', !model.ops.include?([:abort]))
cdef = model.definitions['UCP205']
ok('definisi UCP205 dibuat', !cdef.nil?,
   model.definitions.list.map(&:name).inspect)
ok('7 grup (bearing + nipple)', cdef.entities.groups.length == 7,
   cdef.entities.groups.length.to_s)
ok('semua grup bernama',
   cdef.entities.groups.all? { |g| g.name && !g.name.empty? })
ok('semua grup bermaterial',
   cdef.entities.groups.all? { |g| !g.material.nil? })
ok('mesh tiap grup ada isi',
   cdef.entities.groups.all? do |g|
     mesh = g.entities.meshes[0]
     !mesh.nil? && mesh.points.length > 10 && mesh.polys.length > 10
   end)

puts "\n== atribut (d dan J) =="
ok('shaft_d 25', cdef.get_attribute(A, 'shaft_d_mm') == 25)
ok('bolt spacing J 105', cdef.get_attribute(A, 'bolt_spacing_j_mm') == 105)
ok('center height H 36.5', cdef.get_attribute(A, 'center_height_h_mm') == 36.5)
ok('overall H2 70', cdef.get_attribute(A, 'overall_height_h2_mm') == 70)
ok('base L 140', cdef.get_attribute(A, 'base_length_l_mm') == 140)
ok('base A 38', cdef.get_attribute(A, 'base_width_a_mm') == 38)
ok('bolt M10', cdef.get_attribute(A, 'bolt_size') == 'M10')
ok('bearing OD 52', cdef.get_attribute(A, 'bearing_od_mm') == 52)
ok('massa katalog 0.8', cdef.get_attribute(A, 'mass_catalog_kg') == 0.8)
ok('massa model wajar',
   cdef.get_attribute(A, 'mass_model_kg').to_f > 0.6 &&
   cdef.get_attribute(A, 'mass_model_kg').to_f < 1.2,
   cdef.get_attribute(A, 'mass_model_kg').to_s)
ok('atribut versi', cdef.get_attribute(A, 'version') == '0.13.0')
ok('instance ditambahkan', model.active_entities.instances.length == 1)
ok('instance terseleksi', model.selection.items.length == 1)

puts "\n== generate ulang =="
PB.generate(205)
ok('definisi tidak dobel', model.definitions.list.length == 1,
   model.definitions.list.length.to_s)
ok('instance jadi 2', model.active_entities.instances.length == 2)

puts "\n== opsi =="
PB.generate(205, :bearing => false)
hd = model.definitions['UCP205 housing']
ok('definisi housing', !hd.nil?, model.definitions.list.map(&:name).inspect)
ok('housing 3 grup', hd.entities.groups.length == 3)
ok('housing tanpa bearing_od',
   hd.get_attribute(A, 'bearing_od_mm') == 52)

PB.generate(205, :shaft => true)
sd = model.definitions['UCP205 +shaft']
ok('definisi +shaft', !sd.nil?)
ok('+shaft 8 grup', sd.entities.groups.length == 8)

puts "\n== UCP217 =="
PB.generate(217)
d217 = model.definitions['UCP217']
ok('UCP217 dibuat', !d217.nil?)
ok('UCP217 d 85', d217.get_attribute(A, 'shaft_d_mm') == 85)
ok('UCP217 J 247', d217.get_attribute(A, 'bolt_spacing_j_mm') == 247)
ok('UCP217 bolt M20', d217.get_attribute(A, 'bolt_size') == 'M20')

puts "\n== UCFL205 =="
resl = PB.generate_ucfl(205)
ldef = model.definitions['UCFL205']
ok('UCFL generate', resl.is_a?(Hash) && resl[:ok])
ok('UCFL definisi', !ldef.nil?, model.definitions.list.map(&:name).inspect)
ok('UCFL 5 grup', ldef && ldef.entities.groups.length == 5)
ok('UCFL tipe', ldef.get_attribute(A, 'type') == 'ucfl')
ok('UCFL d 25', ldef.get_attribute(A, 'shaft_d_mm') == 25)
ok('UCFL J 99', ldef.get_attribute(A, 'bolt_spacing_j_mm') == 99)
ok('UCFL H 130', ldef.get_attribute(A, 'flange_length_h_mm') == 130)
ok('UCFL L 68', ldef.get_attribute(A, 'flange_height_l_mm') == 68)
ok('UCFL boss 68', ldef.get_attribute(A, 'boss_dia_mm') == 68)
ok('UCFL housing FL205',
   ldef.get_attribute(A, 'housing_no') == 'FL205')
ok('UCFL label UCFL205', ldef.get_attribute(A, 'unit') == 'UCFL205')
ok('UCFL bearing OD 52', ldef.get_attribute(A, 'bearing_od_mm') == 52)
ok('UCFL housing 1 grup',
   ldef && ldef.entities.groups.count { |g| g.name == 'Housing' } == 1)

puts "\n== self test & dialog =="
PB.self_test
msg = UI.last_message.to_s
ok('self test 0 gagal', msg.include?('0 gagal'), msg.lines.first.to_s.strip)
ok('self test 88 baris OK',
   msg.lines.count { |l| l.start_with?('OK ') } == 88,
   msg.lines.count { |l| l.start_with?('OK ') }.to_s)
ok('self test memuat J',
   msg.include?('J 105'), '')

html = PB::Dialog.html
ok('html callback generate', html.include?('sketchup.pillowblock_generate'))
ok('html callback close', html.include?('sketchup.pillowblock_close'))
ok('html 27 unit UCP', html.scan(/"label":"UCP/).length == 27,
   html.scan(/"label":"UCP/).length.to_s)
ok('html 36 unit UCFL', html.scan(/"label":"UCFL/).length == 36,
   html.scan(/"label":"UCFL/).length.to_s)
ok('html opsi UCFL', html.include?('value="ucfl"'))
ok('html UCFL d 25 ada', html.include?('"label":"UCFL205"'))
ok('html menampilkan d', html.include?('id="kd"'))
ok('html menampilkan J', html.include?('id="kj"'))
ok('html default 205', html.include?("elUnit.value = '205'"))
ok('html data j 105', html.include?('"j":105'))
ok('html toggle bukan checkbox', !html.include?('type="checkbox"'))
ok('html 3 toggle', html.include?('tg_bearing') && html.include?('tg_shaft') &&
   html.include?('tg_nipple'))

puts "\nRINGKASAN: #{$pass} lulus, #{$fail} gagal"
exit($fail.zero? ? 0 : 1)





















