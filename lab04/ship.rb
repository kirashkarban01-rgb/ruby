module SeaBattle
  class Ship
    attr_reader :cells

    def initialize(cells)
      @cells = cells
      @remaining = cells.size
    end

    def hit
      @remaining -= 1
      sunk? ? :sunk : :hit
    end

    def sunk?
      @remaining.zero?
    end
  end
end
