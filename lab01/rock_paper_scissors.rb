STDIN.set_encoding("UTF-8")
STDOUT.set_encoding("UTF-8")

# Кожен ключ перемагає відповідне значення.
beats = { "камінь" => "ножиці", "ножиці" => "папір", "папір" => "камінь" }
wins = 0
losses = 0
draws = 0

puts "Камінь, ножиці, папір. Для завершення введіть «вихід»."

loop do
  print "Ваш вибір: "
  input = gets
  break if input.nil?

  player = input.strip.downcase
  break if player == "вихід"

  unless beats.key?(player)
    puts "Введіть «камінь», «ножиці» або «папір»."
    next
  end

  computer = beats.keys.sample
  puts "Вибір комп'ютера: #{computer.capitalize}"

  if player == computer
    draws += 1
    puts "Нічия!"
  elsif beats[player] == computer
    wins += 1
    puts "Ви перемогли!"
  else
    losses += 1
    puts "Комп'ютер переміг!"
  end

  rounds = wins + losses + draws
  puts "Раундів: #{rounds} | Ваших перемог: #{wins} | Перемог комп'ютера: #{losses} | Нічиїх: #{draws}"
  puts
end
