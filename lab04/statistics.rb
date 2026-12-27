require "json"

module SeaBattle
  class Statistics
    def initialize
      @path = File.join(__dir__, "stats.json")
      @wins = @losses = 0
      return unless File.exist?(@path)

      data = JSON.parse(File.read(@path))
      if data.is_a?(Hash) && %w[wins losses].all? { |k| data[k].is_a?(Integer) && data[k] >= 0 }
        @wins, @losses = data.values_at("wins", "losses")
      else
        warn "Неправильний формат статистики. Рахунок починається з нуля."
      end
    rescue JSON::ParserError, SystemCallError
      warn "Не вдалося прочитати статистику. Рахунок починається з нуля."
    end

    def record(won)
      if won
        @wins += 1
      else
        @losses += 1
      end
      File.write(@path, JSON.generate(wins: @wins, losses: @losses))
    rescue SystemCallError
      warn "Не вдалося записати статистику. Рахунок доступний до закриття гри."
    end

    def show
      puts "Перемог: #{@wins} | Поразок: #{@losses}"
    end
  end
end
