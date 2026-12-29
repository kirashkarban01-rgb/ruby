require "csv"
require_relative "tracker"

STDIN.set_encoding("UTF-8")
STDOUT.set_encoding("UTF-8")

class Console
  def initialize
    @tracker = ExpenseTracker.new
  end

  def run
    loop do
      puts "\nExpenseTracker  |  Записів: #{@tracker.records.size}"
      puts "1 Додати      2 Усі витрати    3 Фільтр       4 Видалити"
      puts "5 Статистика  6 Імпорт JSON    7 Пошук        8 За місяцями"
      puts "9 Експорт CSV                  0 Вихід"
      case ask("Вибір")
      when "1" then add
      when "2" then table(@tracker.records)
      when "3" then filter
      when "4" then delete
      when "5" then statistics
      when "6" then import
      when "7" then search
      when "8" then monthly
      when "9" then export
      when "0" then break
      else puts "Невідома команда. Виберіть число від 0 до 9."
      end
    rescue ExpenseTracker::Error => e
      puts "Помилка! #{e.message}"
    end
  end

  private

  def ask(prompt)
    print "#{prompt}: "
    text = STDIN.gets
    raise EOFError unless text
    raise ExpenseTracker::Error, "Некоректний текст." unless text.valid_encoding? && !text.include?("\0")
    text.strip
  end

  def number(label)
    text = ask(label)
    unless text.match?(/\A[0-9]+\z/) && text.to_i.positive?
      raise ExpenseTracker::Error, "Введіть додатне ціле число."
    end
    text.to_i
  end

  def money(amount)
    format("%d.%02d", amount / 100, amount % 100)
  end

  def total(rows)
    rows.sum { |row| row["amount_in_kopecks"] }
  end

  def sorted(rows)
    rows.sort_by { |row| [row["date"], row["id"]] }
  end

  def table(rows)
    if rows.empty?
      puts "Записів немає."
    else
      puts "  ID | Дата       | Категорія     |   Сума, грн | Опис"
      puts "-" * 70
      sorted(rows).each do |r|
        description = r["description"].gsub(/[[:cntrl:]]/, " ")
        puts format("%4d | %s | %-13s | %11s | %s", r["id"], r["date"],
                    r["category"], money(r["amount_in_kopecks"]), description)
      end
    end
    puts "Разом: #{money(total(rows))} грн"
  end

  def add
    date = ExpenseTracker.date(ask("Дата (YYYY-MM-DD)"))
    amount = number("Сума в копійках")
    category = ExpenseTracker.category(ask("Категорія (#{ExpenseTracker::CATEGORIES.join(', ')})").downcase)
    id = @tracker.add(date, amount, category, ask("Опис"))
    puts "Витрату збережено. ID #{id}, сума #{money(amount)} грн."
  end

  def delete
    id = number("ID витрати")
    row = @tracker.records.find { |r| r["id"] == id }
    raise ExpenseTracker::Error, "Запису з таким ID немає." unless row
    table([row])
    answer = ask("Видалити запис? (так/ні)").downcase
    return puts "Видалення скасовано." unless %w[так y yes].include?(answer)

    @tracker.delete(id)
    puts "Запис №#{id} видалено."
  end

  def filter
    puts "Enter пропускає умову. Дати вводьте у форматі YYYY-MM-DD."
    category = ask("Категорія (#{ExpenseTracker::CATEGORIES.join(', ')})").downcase
    first = ask("Від")
    last = ask("До включно")
    values = [category, first, last].map { |v| v.empty? ? nil : v }
    table(@tracker.filter(*values))
  end

  def statistics
    rows = @tracker.records
    return table(rows) if rows.empty?

    puts "Загальна сума: #{money(total(rows))} грн"
    ExpenseTracker::CATEGORIES.each do |category|
      sum = total(rows.select { |r| r["category"] == category })
      puts format("%-14s %10s грн", category, money(sum))
    end
    max = rows.map { |r| r["amount_in_kopecks"] }.max
    puts "Найбільші витрати (по #{money(max)} грн)"
    table(rows.select { |r| r["amount_in_kopecks"] == max })
    first = ask("Початок періоду (YYYY-MM-DD, Enter — повернутися)")
    return if first.empty?
    last = ask("Кінець періоду (YYYY-MM-DD)")
    period = @tracker.filter(nil, first, last)
    puts "За період #{first} — #{last} включно"
    table(period)
  end

  def import
    path = ask("Шлях до JSON (наприклад examples/sample.json)")
    raise ExpenseTracker::Error, "Вкажіть шлях до файла." if path.empty?
    count = @tracker.import(File.absolute_path(path, __dir__))
    puts "Імпортовано записів: #{count}."
  end

  def search
    query = ask("Текст в описі").downcase
    raise ExpenseTracker::Error, "Введіть текст для пошуку." if query.empty?
    table(@tracker.records.select { |r| r["description"].downcase.include?(query) })
  end

  def monthly
    rows = @tracker.records
    return table(rows) if rows.empty?
    rows.group_by { |r| r["date"][0, 7] }.sort.each do |month, group|
      puts "#{month}  |  Записів: #{group.size}  |  #{money(total(group))} грн"
    end
    puts "Разом: #{money(total(rows))} грн"
  end

  def export
    rows = @tracker.records
    return table(rows) if rows.empty?
    path = File.join(__dir__, "expenses-#{Time.now.strftime('%Y%m%d-%H%M%S-%6N')}.csv")
    File.open(path, "wx:UTF-8") do |file|
      file.write("\uFEFF")
      csv = CSV.new(file)
      csv << ["ID", "Дата", "Категорія", "Сума (грн)", "Опис"]
      sorted(rows).each do |row|
        # Табличний редактор може сприйняти такий опис як формулу.
        text = row["description"]
        text = "'" + text if text.match?(/\A[[:space:]]*[=+@-]/)
        amount = money(row["amount_in_kopecks"])
        csv << [row["id"], row["date"], row["category"], amount, text]
      end
    end
    puts "Експортовано у #{File.basename(path)}."
  rescue SystemCallError, IOError, EncodingError
    raise ExpenseTracker::Error, "Не вдалося створити CSV. Перевірте доступ до папки."
  end
end

if __FILE__ == $PROGRAM_NAME
  begin
    Console.new.run
  rescue ExpenseTracker::Error => e
    warn "Запуск зупинено. #{e.message} Файл expenses.json не змінено."
    exit 1
  rescue EOFError, Interrupt
    puts "\nРоботу завершено."
  end
end
