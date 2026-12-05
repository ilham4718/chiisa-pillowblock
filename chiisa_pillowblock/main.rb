# encoding: UTF-8
# Menu, toolbar, dan pembuatan komponen pillow block UCP.

require 'sketchup.rb'
dir = File.dirname(__FILE__)
require File.join(dir, 'data')
require File.join(dir, 'geom')
require File.join(dir, 'builder')
require File.join(dir, 'dialog')

module Chiisa
  module PillowBlock
    module_function

    def version
      Data::VERSION
    end

    def unit_label(type, number, opts)
      base = case type.to_sym
             when :ucf then Data.label_ucf(number)
             when :ucfl then Data.label_ucfl(number)
             else Data.label(number)
             end
      base += ' housing' if opts[:bearing] == false
      base += ' +shaft' if opts[:shaft] == true
      base
    end

    def options(opts)
      {
        :bearing => opts[:bearing] != false,
        :shaft => opts[:shaft] == true,
        :nipple => opts[:nipple] != false
      }
    end

    def generate(number, opts = {})
      generate_type(:ucp, number, opts)
    end

    def generate_ucf(number, opts = {})
      generate_type(:ucf, number, opts)
    end

    def generate_ucfl(number, opts = {})
      generate_type(:ucfl, number, opts)
    end

    def generate_type(type, number, opts = {})
      type = type.to_sym
      number = number.to_i
      o = options(opts)
      data = case type
             when :ucf then Builder.build_ucf(number, o)
             when :ucfl then Builder.build_ucfl(number, o)
             else Builder.build(number, o)
             end
      name = unit_label(type, number, o)
      attr = 'chiisa_pillowblock'
      note = if o[:bearing]
               format('%.2f kg, katalog %.2f kg', data[:mass],
                      data[:meta][:mass])
             else
               'housing saja'
             end
      msg = format('%s dibuat: d %g, J %g, %d face, %s',
                   name, data[:params][:d], data[:params][:j],
                   data[:polys].length, note)
      place(name, "Chiisa Pillow Block #{name}", data, attr, msg)
    end

    def place(name, op_name, data, attr, message)
      model = Sketchup.active_model
      model.start_operation(op_name, true)
      begin
        cdef = definition_for(model, name, data, attr)
        inst = model.active_entities.add_instance(cdef, ::Geom::Transformation.new)
        model.selection.clear
        model.selection.add(inst)
        model.commit_operation
      rescue StandardError => e
        model.abort_operation
        raise e
      end
      model.active_view.zoom_extents
      { :ok => true, :number => data[:number], :name => name,
        :mass => data[:mass], :message => message }
    end

    def definition_for(model, name, data, attr)
      defs = model.definitions
      existing = defs[name]
      if existing
        return existing if existing.count_used_instances > 0
        defs.remove(existing)
      end
      cdef = defs.add(name)
      data[:groups].each do |g|
        grp = cdef.entities.add_group
        grp.name = g[:name].split('_').map { |s| s.capitalize }.join(' ')
        mesh = ::Geom::PolygonMesh.new(g[:count], data[:polys].length)
        base = g[:start]
        index_map = Array.new(g[:count])
        g[:count].times do |i|
          v = data[:verts][base + i]
          index_map[i] = mesh.add_point(
            ::Geom::Point3d.new(v[0].mm, v[1].mm, v[2].mm)
          )
        end
        data[:polys].each do |fc|
          next unless fc[0] >= base && fc[0] < base + g[:count]
          idx = fc.map { |i| index_map[i - base] }
          if idx.any? { |q| q.to_i <= 0 }
            raise "titik tidak masuk mesh di #{g[:name]}: #{fc.inspect}"
          end
          ok = mesh.add_polygon(*idx)
          raise "add_polygon gagal di #{g[:name]}" if ok.to_i.zero?
        end
        grp.entities.add_faces_from_mesh(mesh, ::Geom::PolygonMesh::AUTO_SOFTEN)
        soften_edges(grp) if g[:soft_edges]
        grp.material = material_for(model, g)
      end
      p = data[:params]
      u = data[:meta]
      cdef.set_attribute(attr, 'unit', data[:label])
      cdef.set_attribute(attr, 'type', p[:type].to_s)
      cdef.set_attribute(attr, 'shaft_d_mm', p[:d])
      cdef.set_attribute(attr, 'bolt_spacing_j_mm', p[:j])
      cdef.set_attribute(attr, 'bolt_size', p[:bolt])
      if p[:type] == :ucf
        cdef.set_attribute(attr, 'flange_l_mm', p[:l])
        cdef.set_attribute(attr, 'flange_thickness_a1_mm', p[:a1])
        cdef.set_attribute(attr, 'boss_length_a_mm', p[:a])
        cdef.set_attribute(attr, 'hole_dia_n_mm', p[:n])
        cdef.set_attribute(attr, 'overall_depth_a0_mm', p[:a0])
        cdef.set_attribute(attr, 'housing_no', p[:housing])
      elsif p[:type] == :ucfl
        cdef.set_attribute(attr, 'flange_length_h_mm', p[:h_overall])
        cdef.set_attribute(attr, 'flange_height_l_mm', p[:l_height])
        cdef.set_attribute(attr, 'flange_thickness_a1_mm', p[:a1])
        cdef.set_attribute(attr, 'boss_length_a2_mm', p[:a2])
        cdef.set_attribute(attr, 'boss_dia_mm', p[:l_height])
        cdef.set_attribute(attr, 'hole_dia_n_mm', p[:n])
        cdef.set_attribute(attr, 'overall_depth_a0_mm', p[:a0])
        cdef.set_attribute(attr, 'housing_no', p[:housing])
      else
        cdef.set_attribute(attr, 'center_height_h_mm', p[:h])
        cdef.set_attribute(attr, 'overall_height_h2_mm', p[:h2])
        cdef.set_attribute(attr, 'base_length_l_mm', p[:l])
        cdef.set_attribute(attr, 'base_width_a_mm', p[:a])
        cdef.set_attribute(attr, 'base_thickness_h1_mm', p[:h1])
        cdef.set_attribute(attr, 'slot_w_mm', p[:n])
        cdef.set_attribute(attr, 'slot_l_mm', p[:n1])
      end
      cdef.set_attribute(attr, 'bearing_od_mm', p[:bd])
      cdef.set_attribute(attr, 'bearing_width_mm', p[:b])
      cdef.set_attribute(attr, 'mass_catalog_kg', u[:mass])
      cdef.set_attribute(attr, 'mass_model_kg', data[:mass].round(3))
      cdef.set_attribute(attr, 'source', Data::SOURCE)
      cdef.set_attribute(attr, 'bearing_source', Data::BEARING_SOURCE)
      cdef.set_attribute(attr, 'version', Data::VERSION)
      cdef
    end

    # Tampilan "cast": diagonal triangulasi dan seam patch disembunyikan,
    # facet silinder di-soften, tepi nyata (puncak boss, rim, lubang) tetap.
    def soften_edges(grp)
      return unless defined?(Sketchup::Edge)
      grp.entities.grep(Sketchup::Edge).each do |e|
        next unless e.faces.length == 2
        n1 = e.faces[0].normal
        n2 = e.faces[1].normal
        ang = n1.angle_between(n2)
        if ang < 1.0 * Math::PI / 180.0
          e.soft = true
          e.smooth = true
          e.hidden = true
        elsif ang < 30.0 * Math::PI / 180.0
          e.soft = true
          e.smooth = true
        else
          e.soft = false
          e.smooth = false
        end
      end
    rescue StandardError
      # Jangan gagalkan pembuatan komponen hanya karena kosmetik edge.
    end

    def material_for(model, g)
      name = format('Chiisa Pillow Block %06X', g[:color])
      mat = model.materials[name] || model.materials.add(name)
      c = g[:color]
      mat.color = Sketchup::Color.new((c >> 16) & 255, (c >> 8) & 255, c & 255)
      mat
    end

    def self_test
      lines = []
      good = 0
      bad = 0
      Data.numbers.each do |number|
        u = Data::UNITS[number]
        begin
          data = Builder.build(number, :nipple => false)
          lo, hi = Builder.bbox(data)
          xlen = hi[0] - lo[0]
          ylen = hi[1] - lo[1]
          zlen = hi[2] - lo[2]
          err = (data[:mass] - u[:mass]) / u[:mass] * 100.0
          ok = (xlen - [u[:a].to_f, u[:b].to_f].max).abs < 2.6 &&
               (ylen - u[:l].to_f).abs < 0.01 &&
               (zlen - u[:h2].to_f).abs < 0.01 &&
               err.abs < 30.0
          ok ? good += 1 : bad += 1
          lines << format('%s %-8s d %-3g J %-3g  %6.1f x %6.1f x %6.1f  %6.2f kg (%+.0f%%)',
                          ok ? 'OK ' : 'BAD', data[:label], u[:d], u[:j],
                          xlen, ylen, zlen, data[:mass], err)
        rescue StandardError => e
          bad += 1
          lines << "BAD UCP#{number} - #{e.class}: #{e.message}"
        end
      end
      Data.ucf_numbers.each do |number|
        u = Data::UCF_UNITS[number]
        begin
          data = Builder.build_ucf(number)
          lo, hi = Builder.bbox(data)
          xlen = hi[0] - lo[0]
          ylen = hi[1] - lo[1]
          zlen = hi[2] - lo[2]
          err = (data[:mass] - u[:mass]) / u[:mass] * 100.0
          ok = (xlen - u[:b].to_f).abs < 0.01 && lo[0].abs < 0.01 &&
               (ylen - u[:l].to_f).abs < 0.01 &&
               (zlen - u[:l].to_f).abs < 0.01 &&
               err.abs < 70.0
          ok ? good += 1 : bad += 1
          lines << format('%s %-8s d %-3g J %-3g  %6.1f x %6.1f x %6.1f  %6.2f kg (%+.0f%%)',
                          ok ? 'OK ' : 'BAD', data[:label], u[:d], u[:j],
                          xlen, ylen, zlen, data[:mass], err)
        rescue StandardError => e
          bad += 1
          lines << "BAD UCF#{number} - #{e.class}: #{e.message}"
        end
      end
      Data.ucfl_numbers.each do |number|
        u = Data::UCFL_UNITS[number]
        begin
          data = Builder.build_ucfl(number)
          lo, hi = Builder.bbox(data)
          xlen = hi[0] - lo[0]
          ylen = hi[1] - lo[1]
          zlen = hi[2] - lo[2]
          err = (data[:mass] - u[:mass]) / u[:mass] * 100.0
          ok = (xlen - u[:b].to_f).abs < 0.01 && lo[0].abs < 0.01 &&
               (ylen - u[:h].to_f).abs < 0.01 &&
               (zlen - u[:l].to_f).abs < 0.01 &&
               err.abs < 30.0
          ok ? good += 1 : bad += 1
          lines << format('%s %-8s d %-3g J %-3g  %6.1f x %6.1f x %6.1f  %6.2f kg (%+.0f%%)',
                          ok ? 'OK ' : 'BAD', data[:label], u[:d], u[:j],
                          xlen, ylen, zlen, data[:mass], err)
        rescue StandardError => e
          bad += 1
          lines << "BAD UCFL#{number} - #{e.class}: #{e.message}"
        end
      end
      UI.messagebox("Chiisa Pillow Block #{Data::VERSION} - Self Test (data)\n" \
                    "#{good} lulus, #{bad} gagal\n\n" + lines.join("\n"))
    end

    # Bangun beberapa model lalu hapus, untuk memastikan jalur komponen jalan.
    def build_test
      items = [[:ucp, 205], [:ucp, 218], [:ucp, 328],
               [:ucf, 205], [:ucf, 314],
               [:ucfl, 205], [:ucfl, 319]]
      lines = []
      good = 0
      bad = 0
      model = Sketchup.active_model
      items.each do |type, number|
        label = case type
                when :ucf then 'UCF' + number.to_s
                when :ucfl then 'UCFL' + number.to_s
                else 'UCP' + number.to_s
                end
        model.start_operation("Chiisa Pillow Block test #{label}", true)
        begin
          data = case type
                 when :ucf then Builder.build_ucf(number, :shaft => true)
                 when :ucfl then Builder.build_ucfl(number, :shaft => true)
                 else Builder.build(number, :shaft => true)
                 end
          cdef = definition_for(model, "TEST #{label}", data,
                                'chiisa_pillowblock')
          inst = model.active_entities.add_instance(cdef,
                                                    ::Geom::Transformation.new)
          model.commit_operation
          good += 1
          lines << format('OK  %s  %d grup, %d face', label,
                          cdef.entities.groups.length, data[:polys].length)
          model.start_operation("Hapus test #{label}", true)
          inst.erase!
          model.definitions.remove(cdef) if cdef.valid?
          model.commit_operation
        rescue StandardError => e
          model.abort_operation
          bad += 1
          lines << "BAD #{label} - #{e.class}: #{e.message}"
        end
      end
      UI.messagebox("Chiisa Pillow Block - Build Test\n" \
                    "#{good} lulus, #{bad} gagal\n\n" + lines.join("\n"))
    end

    def about
      UI.messagebox("Chiisa Pillow Block #{Data::VERSION}\n\n" \
                    "Generator pillow block UCP + UCF + UCFL (FYH):\n" \
                    "- UCP 2 baut (d 12-140), UCF flange 4 baut (d 25-70)\n" \
                    "- UCFL flange 2 baut (d 12-120, 36 unit)\n" \
                    "- housing + insert bearing UC + shaft opsional\n" \
                    "- alas di z=0, sumbu shaft di X, center height H\n\n" \
                    "Sumber dimensi: #{Data::SOURCE}.\n" \
                    "Diameter bearing UC dari tabel standar - " \
                    "perlu verifikasi.\n\n" \
                    'UCP bisa 7-25% lebih berat dari katalog; UCFL 0.13.0 ' \
                    '0-25% lebih ringan karena housing satu shell dan bead ' \
                    'tipis. Model untuk layout, bukan gambar manufaktur.')
    end
  end
end

unless file_loaded?(__FILE__)
  icon_dir = File.join(File.dirname(__FILE__), 'icons')

  cmd = UI::Command.new('Chiisa Pillow Block') { Chiisa::PillowBlock::Dialog.show }
  cmd.menu_text = 'Buat Pillow Block...'
  cmd.tooltip = 'Buat pillow block UCP / UCF / UCFL'
  cmd.status_bar_text = 'Buat pillow block UCP201-UCP328, UCF, UCFL (metrik)'
  cmd.small_icon = File.join(icon_dir, 'pillowblock24.png')
  cmd.large_icon = File.join(icon_dir, 'pillowblock32.png')

  begin
    tb = UI::Toolbar.new('Chiisa Pillow Block')
    tb.add_item(cmd)
    tb.restore
    tb.show
  rescue StandardError => e
    puts "Chiisa Pillow Block: toolbar gagal (#{e.message}), menu tetap dipasang."
  end

  menu = UI.menu('Extensions')
  sub = menu.add_submenu('Chiisa Pillow Block')
  sub.add_item('Buat Pillow Block...') { Chiisa::PillowBlock::Dialog.show }
  sub.add_item('Self Test') { Chiisa::PillowBlock.self_test }
  sub.add_item('Build Test (buat lalu hapus)') { Chiisa::PillowBlock.build_test }
  sub.add_item('Tentang') { Chiisa::PillowBlock.about }

  file_loaded(__FILE__)
end








