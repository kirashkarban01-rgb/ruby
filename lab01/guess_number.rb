STDIN.set_encoding("UTF-8")
STDOUT.set_encoding("UTF-8")

def play_game
  secret = rand(1..100)
  attempts = 0
  puts "Я загадав число від 1 до 100. Спробуйте вгадати!"

  loop do
    print "Ваше число: "
    input = gets
    break if input.nil?

    guess = Integer(input.strip, 10, exception: false)
    unless guess && guess.between?(1, 100)
      puts "Введіть ціле число від 1 до 100."
      next
    end

    # лише коректні спроби.
    attempts += 1
    if guess < secret
      puts "Загадане число більше."
    elsif guess > secret
      puts "Загадане число менше."
    else
      puts "Вгадано! Кількість спроб: #{attempts}"
      break
    end
  end
end

play_game
