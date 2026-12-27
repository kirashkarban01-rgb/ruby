STDIN.set_encoding("UTF-8")
STDOUT.set_encoding("UTF-8")

def word_stats(text)
  # Зберігаємо апострофи й дефіси всередині слів.
  words = text.scan(/[[:alnum:]]+(?:['’ʼ-][[:alnum:]]+)*/)
  longest = words.max_by(&:length)
  unique_count = words.map(&:downcase).uniq.size

  puts "Кількість слів: #{words.size}"
  puts "Найдовше слово: #{longest || 'немає'}"
  puts "Унікальних слів: #{unique_count}"
end

puts "Введіть рядок тексту:"
word_stats(gets.to_s.chomp)
