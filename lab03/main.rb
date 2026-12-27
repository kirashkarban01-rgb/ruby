STDIN.set_encoding("UTF-8")
STDOUT.set_encoding("UTF-8")

class Sudoku
  # Кількість порожніх клітинок на кожному рівні.
  EMPTY = { 4 => [6, 9, 11], 9 => [36, 46, 54] }

  def initialize(size, level)
    @size = size
    @block = size == 4 ? 2 : 3
    @digits = (1..size).to_a
    @cells = (0...size).to_a.product((0...size).to_a)
    @initial = generate(EMPTY[size][level - 1])
    @board = @initial.map(&:dup)
    @history = []
    @moves = @errors = @hints = @undos = 0
  end

  def candidates(board, r, c)
    top = r / @block * @block
    left = c / @block * @block
    block = board[top, @block].flat_map { |row| row[left, @block] }
    @digits - board[r] - board.map { |row| row[c] } - block
  end

  # Для генерації шукаємо один випадковий розв'язок.
  # Для перевірки унікальності зупиняємося після другого.
  def solve(board, limit, randomize = false)
    best = nil
    @cells.each do |r, c|
      next unless board[r][c].zero?

      options = candidates(board, r, c)
      return [] if options.empty?
      best = [r, c, options] if best.nil? || options.size < best.last.size
      break if options.size == 1
    end
    return [board.map(&:dup)] if best.nil?

    # Спочатку заповнюємо клітинку з найменшою кількістю варіантів.
    r, c, options = best
    options.shuffle! if randomize
    results = []
    options.each do |number|
      board[r][c] = number
      results.concat(solve(board, limit - results.size, randomize))
      board[r][c] = 0
      break if results.size >= limit
    end
    results
  end

  def generate(target)
    empty = Array.new(@size) { Array.new(@size, 0) }

    # Якщо за один прохід не вдалося прибрати потрібну кількість
    # чисел, пробуємо інший порядок видалення.
    loop do
      @solution = solve(empty, 1, true).first
      puzzle = @solution.map(&:dup)
      removed = 0
      @cells.shuffle.each do |r, c|
        puzzle[r][c] = 0
        if solve(puzzle, 2).size == 1
          removed += 1
          return puzzle if removed == target
        else
          puzzle[r][c] = @solution[r][c]
        end
      end
    end
  end

  def display
    separator = "  +" + ("-" * (2 * @block + 1) + "+") * @block
    columns = (1..@size).each_slice(@block).map { |group| group.join(" ") }
    puts "    " + columns.join("   ")
    @board.each_with_index do |row, i|
      puts separator if (i % @block).zero?
      cells = row.map { |value| value.zero? ? "." : value }
      groups = cells.each_slice(@block).map { |group| group.join(" ") }
      puts "#{i + 1} | " + groups.join(" | ") + " |"
    end
    puts separator
    puts "Ходів: #{@moves} | Помилок: #{@errors} | Підказок: #{@hints} | Скасувань: #{@undos}"
  end

  def mistake(message)
    @errors += 1
    puts "Помилка! #{message}"
  end

  def move(input)
    parts = input.split
    unless parts.size == 3 && parts.all? { |s| s.match?(/\A[1-9]\z/) && s.to_i <= @size }
      return mistake("Введіть три числа від 1 до #{@size} через пробіл.")
    end

    row, col, value = parts.map(&:to_i)
    # У масиві індекси починаються з нуля.
    r = row - 1
    c = col - 1
    return mistake("Початкове число змінювати заборонено.") unless @initial[r][c].zero?
    return mistake("Це число вже стоїть у клітинці.") if @board[r][c] == value
    return mistake("Число #{value} вже є в рядку.") if @board[r].include?(value)
    return mistake("Число #{value} вже є у стовпці.") if @board.any? { |line| line[c] == value }

    top = r / @block * @block
    left = c / @block * @block
    if @board[top, @block].any? { |line| line[left, @block].include?(value) }
      return mistake("Число #{value} вже є в блоці.")
    end

    @history << [r, c, @board[r][c]]
    @board[r][c] = value
    @moves += 1
  end

  def undo
    return puts "Поки немає ходів для скасування." if @history.empty?

    r, c, previous = @history.pop
    @board[r][c] = previous
    @undos += 1
    puts "Останній хід скасовано."
  end

  def hint
    @hints += 1
    empty = nil
    @board.each_with_index do |row, r|
      row.each_with_index do |value, c|
        answer = @solution[r][c]
        if value.zero?
          empty ||= [r + 1, c + 1, answer]
        elsif value != answer
          return puts "Перевірте рядок #{r + 1}, стовпець #{c + 1}. Там має бути #{answer}."
        end
      end
    end
    r, c, answer = empty
    puts "Підказка: рядок #{r}, стовпець #{c} — число #{answer}."
  end

  def won?
    # Початкові числа коректні, а кожен хід уже пройшов перевірку правил.
    @board.none? { |row| row.include?(0) }
  end

  def play
    puts "Судоку #{@size}×#{@size}. Крапка — порожня клітинка."
    puts "Введіть рядок, стовпець і число через пробіл."
    puts "Команди: підказка (h), назад (u), вихід (q)."
    display
    loop do
      print "Ваш хід: "
      input = STDIN.gets&.strip&.downcase
      case input
      when nil, "вихід", "q"
        puts "Гру завершено."
        break
      when "назад", "u"
        undo
      when "підказка", "h"
        hint
      else
        move(input)
      end
      display
      if won?
        puts "Вітаємо! Ви розв’язали судоку!"
        break
      end
    end
  end
end

def choose(prompt, options)
  loop do
    print prompt
    input = STDIN.gets&.strip&.downcase
    return nil if [nil, "q", "вихід"].include?(input)
    return input.to_i if options.include?(input)

    puts "Оберіть один із варіантів: #{options.join(', ')}."
  end
end

if __FILE__ == $PROGRAM_NAME
  size = choose("Розмір поля (4 або 9, q — вихід): ", %w[4 9])
  exit unless size
  level = choose("Рівень (1 — легкий, 2 — середній, 3 — складний): ", %w[1 2 3])
  Sudoku.new(size, level).play if level
end
