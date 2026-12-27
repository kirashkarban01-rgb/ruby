require_relative "board"
require_relative "statistics"

module SeaBattle
  class Game
    RESULTS = { miss: "промах", hit: "влучання", sunk: "корабель знищено" }.freeze
    LEGEND = "S — корабель, . — вода, ? — невідомо, o — промах, X — влучання, # — знищено."

    def initialize
      @stats = Statistics.new
    end

    def run
      loop do
        puts "\nМОРСЬКИЙ БІЙ"
        @stats.show
        puts "1 — Нова гра   2 — Правила   3 — Статистика   0 — Вихід"
        case read_input("Ваш вибір: ")
        when "1" then play
        when "2" then rules
        when "3" then @stats.show
        when nil, "0", "q", "вихід" then break
        else puts "Оберіть 1, 2, 3 або 0."
        end
      end
    end

    private

    def read_input(prompt)
      print prompt
      STDIN.gets&.scrub&.strip&.downcase
    end

    def rules
      puts "На кожному полі 10×10 є 10 кораблів довжиною 4, 3, 3, 2, 2, 2, 1, 1, 1, 1."
      puts "Кораблі не торкаються навіть по діагоналі. Першим стріляєте ви."
      puts "Введіть стовпець і рядок, наприклад A1 або J10. Після влучання стріляйте ще раз."
      puts "Промах передає хід супернику. Помилкове введення не забирає хід."
      puts "Знищте весь флот суперника. Команда q повертає в меню без зміни рахунку."
      puts LEGEND
    end

    def display
      puts "\nВаше поле                  Поле суперника"
      @player.lines.zip(@enemy.lines(hidden: true)).each { |a, b| puts "#{a}     #{b}" }
      puts "Ваших кораблів: #{@player.remaining}          Кораблів суперника: #{@enemy.remaining}"
    end

    def play
      @player = Board.new
      @enemy = Board.new
      # Беремо кожну координату з перемішаного списку лише один раз.
      targets = Coordinates::CELLS.shuffle
      puts LEGEND
      display
      loop do
        input = read_input("Ваш постріл (A1–J10, q — меню): ")
        return if [nil, "q", "вихід"].include?(input)

        begin
          cell = Coordinates.parse(input)
          result = @enemy.shoot(cell)
        rescue CoordinateError => e
          puts "Помилка! #{e.message}"
          next
        end
        puts "Ви → #{Coordinates.label(cell)}: #{RESULTS[result]}!"
        if result == :miss
          loop do
            target = targets.pop
            shot = @player.shoot(target)
            puts "Комп’ютер → #{Coordinates.label(target)}: #{RESULTS[shot]}!"
            break if shot == :miss || @player.remaining.zero?
          end
        end
        display
        break if @enemy.remaining.zero? || @player.remaining.zero?
      end

      won = @enemy.remaining.zero?
      puts won ? "Ви перемогли!" : "Ви програли. Комп’ютер переміг!"
      @stats.record(won)
    end
  end
end
