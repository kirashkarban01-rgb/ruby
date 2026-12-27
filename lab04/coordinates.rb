module SeaBattle
  class CoordinateError < StandardError; end
  class RepeatShotError < CoordinateError; end

  module Coordinates
    LETTERS = ("A".."J").to_a.freeze
    CELLS = (0...10).to_a.product((0...10).to_a).freeze

    def self.parse(text)
      match = /\A([A-J])\s*(10|[1-9])\z/.match(text.strip.upcase)
      raise CoordinateError, "Введіть латинську літеру A–J і число 1–10, наприклад B7." unless match

      [match[2].to_i - 1, LETTERS.index(match[1])]
    end

    def self.label(cell)
      row, col = cell
      "#{LETTERS[col]}#{row + 1}"
    end
  end
end
