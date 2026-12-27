require_relative "orders"

STDIN.set_encoding("UTF-8")
STDOUT.set_encoding("UTF-8")

class Console
  include Shop

  def ask(label)
    print "#{label}: "
    input = STDIN.gets
    raise EOFError unless input
    input.scrub.strip.downcase
  end

  def show(rows)
    return puts "Замовлень не знайдено." if rows.empty?
    puts "ID | Клієнт     | Категорія     | Статус     | Сума, грн"
    puts "-" * 57
    rows.each do |o|
      puts format("%2d | %-10s | %-13s | %-10s | %9s",
                  o[:id], o[:customer], o[:category], o[:status], money(o[:amount]))
    end
    puts "Кількість замовлень: #{rows.size}"
  end

  def filter
    status = ask("Статус (paid, pending, cancelled або Enter для всіх)")
    category = ask("Категорія (books, electronics, clothing або Enter для всіх)")
    unless status.empty? || ORDERS.any? { |o| o[:status] == status }
      return puts "Невідомий статус."
    end
    unless category.empty? || ORDERS.any? { |o| o[:category] == category }
      return puts "Невідома категорія."
    end
    results = filter_orders(ORDERS) do |o|
      (status.empty? || o[:status] == status) && (category.empty? || o[:category] == category)
    end
    show(results)
  end

  def discounts
    RULES.keys.each_with_index { |title, i| puts "#{i + 1} — #{title}" }
    puts "4 — Найвигідніша знижка для кожного замовлення"
    choice = ask("Виберіть правило")
    return puts "Виберіть число від 1 до 4." unless %w[1 2 3 4].include?(choice)

    rule = RULES.values[choice.to_i - 1]
    puts "Розрахунок для всіх статусів, суми у гривнях"
    puts "ID | Категорія     |        До |     Після |  Економія"
    puts "-" * 53
    ORDERS.each do |original|
      copy = rule ? apply_discount(original, rule) : best_discount(original)
      saved = original[:amount] - copy[:amount]
      puts format("%2d | %-13s | %9s | %9s | %9s", original[:id], original[:category],
                  money(original[:amount]), money(copy[:amount]), money(saved))
    end
    puts "Початкові суми не змінено. Знижки не сумуються."
  end

  def stats(rows, label)
    s = statistics(rows)
    puts "#{label} — замовлень: #{s[:count]}, оплачено: #{s[:paid]}"
    puts "Сума оплачених: #{money(s[:total])} грн | Середній чек: #{money(s[:average])} грн"
  end

  def run
    loop do
      puts "\nІНТЕРНЕТ-МАГАЗИН • ЗАМОВЛЕННЯ"
      puts "1 Усі замовлення     2 Фільтр             3 Знижки"
      puts "4 Описи (Proc)       5 Статистика         6 За категоріями"
      puts "7 Пошук за клієнтом  0 Вихід"
      case ask("Вибір")
      when "1" then show(ORDERS)
      when "2" then filter
      when "3" then discounts
      when "4" then puts process_orders(ORDERS, DESCRIPTION)
      when "5" then stats(ORDERS, "Усього")
      when "6"
        ORDERS.group_by { |o| o[:category] }.each { |category, rows| stats(rows, category) }
      when "7"
        query = ask("Ім’я або його частина")
        if query.empty?
          puts "Введіть ім’я для пошуку."
        else
          show(filter_orders(ORDERS) { |o| o[:customer].downcase.include?(query) })
        end
      when "0" then break
      else puts "Невідома команда. Виберіть число від 0 до 7."
      end
    end
  rescue EOFError, Interrupt
    puts "\nРоботу завершено."
  end
end

Console.new.run if __FILE__ == $PROGRAM_NAME
