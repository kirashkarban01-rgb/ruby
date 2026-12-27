require_relative "coordinates"
require_relative "ship"

module SeaBattle
  class Board
    FLEET = [4, 3, 3, 2, 2, 2, 1, 1, 1, 1].freeze

    def initialize
      @shots = {}
      # Якщо для наступного корабля не залишилось місця, починаємо заново.
      loop do
        @ships = []
        @occupied = {}
        @blocked = {}
        break if FLEET.all? { |length| place(length) }
      end
    end

    def shoot(cell)
      raise CoordinateError, "Клітинка поза полем." unless Coordinates::CELLS.include?(cell)
      raise RepeatShotError, "Ви вже стріляли в цю клітинку. Оберіть іншу." if @shots.key?(cell)

      ship = @occupied[cell]
      @shots[cell] = ship ? ship.hit : :miss
    end

    def remaining
      @ships.count { |ship| !ship.sunk? }
    end

    def lines(hidden: false)
      rows = ["   " + Coordinates::LETTERS.join(" ")]
      10.times do |r|
        symbols = 10.times.map { |c| symbol([r, c], hidden) }
        rows << format("%2d %s", r + 1, symbols.join(" "))
      end
      rows
    end

    private

    def place(length)
      Coordinates::CELLS.shuffle.each do |r, c|
        [[0, 1], [1, 0]].shuffle.each do |dr, dc|
          cells = Array.new(length) { |i| [r + i * dr, c + i * dc] }
          next if cells.any? { |y, x| y >= 10 || x >= 10 || @blocked[[y, x]] }

          ship = Ship.new(cells)
          @ships << ship
          # Забороняємо сусідні клітинки, включно з діагоналями.
          ship.cells.each do |y, x|
            @occupied[[y, x]] = ship
            (y - 1..y + 1).each do |row|
              (x - 1..x + 1).each { |col| @blocked[[row, col]] = true }
            end
          end
          return true
        end
      end
      false
    end

    def symbol(cell, hidden)
      return "o" if @shots[cell] == :miss
      return @occupied[cell].sunk? ? "#" : "X" if @shots.key?(cell)
      return "?" if hidden

      @occupied.key?(cell) ? "S" : "."
    end
  end
end
