# encoding: UTF-8
# Chiisa Pillow Block - loader extension untuk SketchUp.
# Pasang berkas ini + folder chiisa_pillowblock ke folder Plugins.

require 'sketchup.rb'
require 'extensions.rb'

module Chiisa
  module PillowBlock
    PLUGIN_ROOT = File.dirname(__FILE__) unless defined?(PLUGIN_ROOT)

    unless file_loaded?(__FILE__)
      ext = SketchupExtension.new(
        'Chiisa Pillow Block',
        File.join(PLUGIN_ROOT, 'chiisa_pillowblock', 'main.rb')
      )
      ext.description = 'Generator pillow block UCP (FYH) d 12-85 mm: ' \
                        'housing, insert bearing UC, dan shaft opsional.'
      ext.version = '0.13.0'
      ext.creator = 'Chiisa'
      ext.copyright = '2026'
      Sketchup.register_extension(ext, true)
      file_loaded(__FILE__)
    end
  end
end
















