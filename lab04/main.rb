STDIN.set_encoding("UTF-8")
STDOUT.set_encoding("UTF-8")
require_relative "game"

begin
  SeaBattle::Game.new.run
rescue Interrupt
  puts "\nГру завершено."
end
