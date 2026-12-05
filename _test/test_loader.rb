# encoding: UTF-8
# Uji loader: pastikan chiisa_pillowblock.rb memuat extension tanpa error.
$LOAD_PATH.unshift(File.join(__dir__, 'stub_lib'))
require 'sketchup'
require 'extensions'

SRC = File.expand_path('..', __dir__)
begin
  load File.join(SRC, 'chiisa_pillowblock.rb')
  puts 'loader ok'
  puts "loaded: #{file_loaded?(File.join(SRC, 'chiisa_pillowblock.rb'))}"
  puts "menu items: #{UI.menu('Extensions').items.inspect}"
  puts "version: #{Chiisa::PillowBlock::Data::VERSION}"
rescue StandardError => e
  puts "FAIL #{e.class}: #{e.message}"
  puts e.backtrace.first(6)
  exit 1
end

