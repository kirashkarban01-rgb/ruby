STDIN.set_encoding("UTF-8")
STDOUT.set_encoding("UTF-8")

puts "1 — Аналіз тексту"
puts "2 — Вгадай число"
puts "3 — Камінь, ножиці, папір"
print "Виберіть завдання: "
case STDIN.gets&.strip
when "1" then require_relative "word_stats"
when "2" then require_relative "guess_number"
when "3" then require_relative "rock_paper_scissors"
else puts "Виберіть число від 1 до 3."
end
