# encoding: UTF-8
# Panel HtmlDialog: pilih tipe (UCP/UCF) + unit, lihat d dan J, toggle bagian.

require 'json'

module Chiisa
  module PillowBlock
    module Dialog
      module_function

      def unit_row(type, number)
        if type.to_sym == :ucf
          u = Data.ucf(number)
          d = Builder.build_ucf(number)
          {
            'type' => 'ucf', 'n' => number,
            'label' => Data.label_ucf(number),
            'd' => u[:d], 'j' => u[:j], 'l' => u[:l], 'a' => u[:a],
            'a1' => u[:a1], 'a0' => u[:a0], 'nh' => u[:n],
            'bolt' => u[:bolt], 'bd' => u[:bd], 'bc' => u[:bc],
            'b' => u[:b], 's' => u[:s],
            'mass' => u[:mass], 'mass_model' => d[:mass].round(2)
          }
        elsif type.to_sym == :ucfl
          u = Data.ucfl(number)
          d = Builder.build_ucfl(number)
          {
            'type' => 'ucfl', 'n' => number,
            'label' => Data.label_ucfl(number),
            'd' => u[:d], 'j' => u[:j], 'h' => u[:h], 'l' => u[:l],
            'a' => u[:a], 'a1' => u[:a1], 'a2' => u[:a2], 'a0' => u[:a0],
            'nh' => u[:n], 'bolt' => u[:bolt], 'bd' => u[:bd],
            'bc' => u[:bc], 'b' => u[:b], 's' => u[:s],
            'mass' => u[:mass], 'mass_model' => d[:mass].round(2)
          }
        else
          u = Data.unit(number)
          d = Builder.build(number)
          {
            'type' => 'ucp', 'n' => number,
            'label' => Data.label(number),
            'd' => u[:d], 'j' => u[:j], 'h' => u[:h], 'h2' => u[:h2],
            'l' => u[:l], 'a' => u[:a], 'h1' => u[:h1],
            'slot_w' => u[:n], 'slot_l' => u[:n1], 'bolt' => u[:bolt],
            'bd' => u[:bd], 'bc' => u[:bc], 'b' => u[:b], 's' => u[:s],
            'mass' => u[:mass], 'mass_model' => d[:mass].round(2)
          }
        end
      end

      def data_json
        @data_json ||= begin
          ucp = Data.numbers.map { |n| unit_row(:ucp, n) }
          ucf = Data.ucf_numbers.map { |n| unit_row(:ucf, n) }
          ucfl = Data.ucfl_numbers.map { |n| unit_row(:ucfl, n) }
          JSON.generate('ucp' => ucp, 'ucf' => ucf, 'ucfl' => ucfl)
        end
      end

      def html
        <<HTML
<!DOCTYPE html>
<html><head><meta charset="utf-8">
<style>
  html,body { margin:0; padding:0; }
  body { font-family:"Segoe UI",Arial,sans-serif; font-size:12px;
         background:#f6f6f3; color:#222; padding:10px; }
  h1 { font-size:13px; margin:0 0 2px 0; font-weight:600; }
  .sub { color:#666; font-size:11px; margin-bottom:8px; }
  label { display:block; color:#666; font-size:10.5px; margin-top:8px; }
  select { width:100%; padding:5px; font-size:12px; }
  .key { background:#eef3f7; border:1px solid #cfdde7; border-radius:4px;
         padding:6px 8px; margin-top:8px; }
  .key div { display:block; font-size:11.5px; color:#24506e; }
  .key b { font-size:15px; color:#123c58; }
  table { border-collapse:collapse; width:100%; margin-top:8px; }
  td { padding:3px 2px; border-bottom:1px solid #e4e4df; font-size:11.5px; }
  td.k { color:#666; width:56%; }
  td.v { text-align:right; font-variant-numeric:tabular-nums; }
  .tg { width:100%; margin-top:6px; padding:6px; font-size:11.5px;
        border-radius:4px; cursor:pointer; text-align:left;
        border:1px solid #c9c9c3; background:#ecece8; color:#555; }
  .tg.on { background:#dfeaf2; border-color:#8fb3cc; color:#1d4a68;
           font-weight:600; }
  .tg span { float:right; font-weight:700; }
  button { width:100%; padding:8px; font-size:12px; margin-top:9px;
           border-radius:4px; cursor:pointer; }
  #gen { background:#2f6f9f; color:#fff; border:1px solid #2a628d; }
  #close { background:#e9e9e5; border:1px solid #cfcfc9; }
  #status { margin-top:8px; font-size:11px; color:#444; min-height:30px;
            background:#fff; border:1px solid #e4e4df; border-radius:3px;
            padding:5px; }
  #status.err { color:#a33; }
  .note { color:#777; font-size:10.5px; margin-top:6px; }
</style></head>
<body>
<h1>Pillow Block UCP / UCF / UCFL</h1>
<div class="sub">FYH &middot; metrik &middot; 2-bolt, 4-bolt &amp; 2-bolt flange</div>

<label>Tipe</label>
<select id="type">
  <option value="ucp">UCP &mdash; 2 baut, alas</option>
  <option value="ucf">UCF &mdash; 4 baut, flange</option>
  <option value="ucfl">UCFL &mdash; 2 baut, flange</option>
</select>

<label>Unit</label>
<select id="unit"></select>

<div class="key">
  <div>d (shaft) <b id="kd">-</b> mm</div>
  <div>J (jarak baut) <b id="kj">-</b> mm</div>
</div>

<table><tbody id="rows"></tbody></table>

<button class="tg on" id="tg_bearing">Insert bearing UC <span>ON</span></button>
<button class="tg off" id="tg_shaft">Shaft stub <span>OFF</span></button>
<button class="tg on" id="tg_nipple">Grease nipple <span>ON</span></button>

<button id="gen">Buat Pillow Block</button>
<button id="close">Tutup</button>
<div id="status">Pilih unit, lalu klik Buat Pillow Block.</div>
<div class="note" id="note">UCP: alas di z=0, sumbu shaft di X.</div>
<script>
  var DATA = #{data_json};
  var elType = document.getElementById('type');
  var elUnit = document.getElementById('unit');
  var st = { bearing: true, shaft: false, nipple: true };

  function list() { return DATA[elType.value] || []; }

  function row() {
    var n = parseInt(elUnit.value, 10);
    var arr = list();
    for (var i = 0; i < arr.length; i++) {
      if (arr[i].n === n) { return arr[i]; }
    }
    return null;
  }

  function fillUnits() {
    elUnit.innerHTML = '';
    list().forEach(function (u) {
      var o = document.createElement('option');
      o.value = u.n;
      o.text = u.label + '  \\u00b7  d ' + u.d + '  \\u00b7  J ' + u.j;
      elUnit.appendChild(o);
    });
    elUnit.value = '205';
    var note = {
      ucf: 'UCF: flange di x=0 (bidang YZ), sumbu shaft di X.',
      ucfl: 'UCFL: flange 2 baut di x=0, housing satu shell + fillet + bead tepi.',
      ucp: 'UCP: alas di z=0, sumbu shaft di X, center height H.'
    };
    document.getElementById('note').textContent = note[elType.value];
    var nip = document.getElementById('tg_nipple');
    nip.style.display = (elType.value === 'ucp') ? 'block' : 'none';
  }

  function setRows(listRows) {
    var tb = document.getElementById('rows');
    tb.innerHTML = '';
    listRows.forEach(function (r) {
      var tr = document.createElement('tr');
      var a = document.createElement('td');
      a.className = 'k';
      a.textContent = r[0];
      var b = document.createElement('td');
      b.className = 'v';
      b.textContent = r[1];
      tr.appendChild(a);
      tr.appendChild(b);
      tb.appendChild(tr);
    });
  }

  function show() {
    var u = row();
    if (!u) { return; }
    document.getElementById('kd').textContent = u.d;
    document.getElementById('kj').textContent = u.j;
    var m = st.bearing ? u.mass_model : (u.mass_model - 0.2);
    if (u.type === 'ucf') {
      setRows([
        ['Flange (L)', u.l + ' mm'],
        ['Tebal flange (A1)', u.a1 + ' mm'],
        ['Kedalaman (A)', u.a + ' mm'],
        ['Lubang baut (N)', u.nh + ' mm'],
        ['Baut', u.bolt],
        ['Bearing UC', 'OD ' + u.bd + ' mm, lebar ' + u.b + ' mm'],
        ['Berat katalog', u.mass.toFixed(2) + ' kg'],
        ['Berat model', m.toFixed(2) + ' kg (perkiraan)']
      ]);
    } else if (u.type === 'ucfl') {
      setRows([
        ['Panjang flange (H)', u.h + ' mm'],
        ['Tinggi flange (L)', u.l + ' mm'],
        ['Tebal flange (A1)', u.a1 + ' mm'],
        ['Boss (A2)', u.a2 + ' mm'],
        ['Lubang baut (N)', u.nh + ' mm'],
        ['Baut', u.bolt],
        ['Bearing UC', 'OD ' + u.bd + ' mm, lebar ' + u.b + ' mm'],
        ['Berat katalog', u.mass.toFixed(2) + ' kg'],
        ['Berat model', m.toFixed(2) + ' kg (perkiraan)']
      ]);
    } else {
      setRows([
        ['Tinggi sumbu (H)', u.h + ' mm'],
        ['Tinggi total (H2)', u.h2 + ' mm'],
        ['Alas L \\u00d7 A', u.l + ' \\u00d7 ' + u.a + ' mm'],
        ['Tebal alas (H1)', u.h1 + ' mm'],
        ['Slot baut', u.slot_w + ' \\u00d7 ' + u.slot_l + ' mm'],
        ['Baut', u.bolt],
        ['Bearing UC', 'OD ' + u.bd + ' mm, lebar ' + u.b + ' mm'],
        ['Berat katalog', u.mass.toFixed(2) + ' kg'],
        ['Berat model', m.toFixed(2) + ' kg (perkiraan)']
      ]);
    }
    statusIdle();
  }

  function setStatus(msg, ok) {
    var s = document.getElementById('status');
    s.textContent = msg;
    s.className = ok ? '' : 'err';
  }
  function statusIdle() {
    setStatus('Siap. d dan J mengikuti tabel FYH.', true);
  }

  function toggle(key, el) {
    st[key] = !st[key];
    el.className = 'tg ' + (st[key] ? 'on' : 'off');
    el.getElementsByTagName('span')[0].textContent = st[key] ? 'ON' : 'OFF';
    show();
  }

  elType.onchange = function () { fillUnits(); show(); };
  elUnit.onchange = show;
  document.getElementById('tg_bearing').onclick = function () {
    toggle('bearing', this);
  };
  document.getElementById('tg_shaft').onclick = function () {
    toggle('shaft', this);
  };
  document.getElementById('tg_nipple').onclick = function () {
    toggle('nipple', this);
  };

  fillUnits();
  show();

  document.getElementById('gen').onclick = function () {
    var pre = { ucp: 'UCP', ucf: 'UCF', ucfl: 'UCFL' }[elType.value];
    setStatus('Membuat ' + pre + elUnit.value + '...', true);
    sketchup.pillowblock_generate(elType.value,
                                  parseInt(elUnit.value, 10),
                                  st.bearing ? 1 : 0,
                                  st.shaft ? 1 : 0,
                                  st.nipple ? 1 : 0);
  };
  document.getElementById('close').onclick = function () {
    sketchup.pillowblock_close();
  };
</script>
</body></html>
HTML
      end

      def show
        if @dialog && @dialog.visible?
          @dialog.bring_to_front
          return @dialog
        end
        @dialog = UI::HtmlDialog.new(
          :dialog_title => 'Chiisa Pillow Block',
          :preferences_key => 'chiisa_pillowblock_dialog',
          :scrollable => false,
          :resizable => false,
          :width => 340,
          :height => 660,
          :style => UI::HtmlDialog::STYLE_DIALOG
        )
        @dialog.set_html(html)
        @dialog.add_action_callback('pillowblock_generate') do |_ctx, type,
                                                                 unit, bearing,
                                                                 shaft, nipple|
          begin
            res = if type.to_s == 'ucf'
                    Chiisa::PillowBlock.generate_ucf(
                      unit.to_i,
                      :bearing => bearing.to_i != 0,
                      :shaft => shaft.to_i != 0
                    )
                  elsif type.to_s == 'ucfl'
                    Chiisa::PillowBlock.generate_ucfl(
                      unit.to_i,
                      :bearing => bearing.to_i != 0,
                      :shaft => shaft.to_i != 0
                    )
                  else
                    Chiisa::PillowBlock.generate(
                      unit.to_i,
                      :bearing => bearing.to_i != 0,
                      :shaft => shaft.to_i != 0,
                      :nipple => nipple.to_i != 0
                    )
                  end
            @dialog.execute_script("setStatus(#{res[:message].inspect}, true);")
          rescue StandardError => e
            puts "Chiisa Pillow Block: #{e.class}: #{e.message}"
            @dialog.execute_script(
              "setStatus(#{('Gagal: ' + e.message).inspect}, false);"
            )
          end
        end
        @dialog.add_action_callback('pillowblock_close') do |_ctx|
          @dialog.close
        end
        @dialog.show
        @dialog
      end
    end
  end
end

