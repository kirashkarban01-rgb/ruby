STDIN.set_encoding("UTF-8")
STDOUT.set_encoding("UTF-8")

def cut(cake)
  # Приймаємо латинську «o» та кириличну «о»
  rows = cake.tr("о", "o").lines.map { |line| line.gsub(/\s/, "") }
  return [] if rows.empty?

  height = rows.size
  width = rows.first.size
  return [] unless rows.all? { |row| row.size == width && row.match?(/\A[.o]+\z/) }

  raisins = rows.join.count("o")
  return [] unless raisins.between?(2, 9)
  return [] unless (height * width) % raisins == 0

  area = height * width / raisins
  # Спочатку пробуємо найширші прямокутники заданої площі
  widths = width.downto(1).select { |w| area % w == 0 && area / w <= height }

  # filled[r] — кількість уже зайнятих клітинок зліва в рядку r
  filled = Array.new(height, 0)
  pieces = []

  search = lambda do
    y = filled.index { |length| length < width }
    return true if y.nil?

    x = filled[y]
    widths.each do |w|
      h = area / w
      next if x + w > width || y + h > height

      # Усі рядки шматка мають бути вільними від стовпця x
      range = y...(y + h)
      next unless range.all? { |r| filled[r] == x }

      piece = range.map { |r| rows[r][x, w] }.join("\n")
      next unless piece.count("o") == 1

      range.each { |r| filled[r] += w }
      pieces << piece
      return true if search.call

      # Якщо решту пирога розрізати не вдалося, скасовуємо вибір
      pieces.pop
      range.each { |r| filled[r] -= w }
    end
    false
  end

  search.call ? pieces : []
end

if __FILE__ == $PROGRAM_NAME
  puts "Введіть пиріг по рядках. Крапка — тісто, o — родзинка."
  puts "Після останнього рядка натисніть Enter ще раз."
  lines = []
  while (line = gets)
    break if line.strip.empty?
    lines << line.chomp
  end

  pieces = cut(lines.join("\n"))
  if pieces.empty?
    puts "[]"
    puts "Перевірте введення або спробуйте інший пиріг. Розрізання не знайдено."
  else
    puts "Кількість шматків: #{pieces.size}"
    puts "["
    puts pieces.join("\n,\n")
    puts "]"
  end
end
