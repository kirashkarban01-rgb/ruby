# frozen_string_literal: true

require_relative "event_bus"

STDIN.set_encoding("UTF-8")
STDOUT.set_encoding("UTF-8")

class Console
  def initialize
    @bus = EventBus.new
    @bus.on_error do |event, error, id|
      puts "Помилка події #{event}, підписник №#{id || '—'}: #{error.message}"
    end
    configure_middleware
    configure_events
  end

  def configure_middleware
    @bus.use(Proc.new do |data, next_handler|
      puts "Middleware 1 — видалення крайніх пробілів."
      next_handler.call(data.merge(text: data[:text].strip))
    end)
    @bus.use(lambda do |data, next_handler|
      if data[:blocked]
        puts "Middleware 2 — обробку зупинено до виклику підписників."
      else
        puts "Middleware 2 — перетворення тексту на великі літери."
        next_handler.call(data.merge(text: data[:text].upcase))
      end
    end)
  end

  def configure_events
    @bus.add_filter(:order, ->(data) { data[:amount].is_a?(Integer) })
    @bus.add_filter(:order, ->(data) { data[:amount].positive? })
    @bus.subscribe(:order) { |data| puts "Склад — #{data[:text]}, #{data[:amount]} грн." }
    @bus.subscribe(:order) { |data| puts "Каса — отримано суму #{data[:amount]} грн." }

    @bus.subscribe(:demo) { |_data| raise "Тестовий збій сповіщення" }
    @bus.subscribe(:demo) { |data| puts "Наступний підписник працює — #{data[:text]}." }

    # Створюємо ліміт один раз на весь сеанс.
    @bus.add_filter(:notice, create_rate_limiter(3))
    @bus.subscribe(:notice) { |data| puts "Сповіщення — #{data[:text]}." }
  end

  def ask(prompt)
    print "#{prompt}: "
    line = STDIN.gets
    raise EOFError unless line
    line.scrub.strip
  end

  def order
    text = ask("Сума замовлення в цілих гривнях")
    amount = Integer(text, 10, exception: false)
    accepted = @bus.publish(:order, { amount: amount, text: "  замовлення  " })
    puts accepted ? "Подію опубліковано." : "Фільтр відхилив подію. Потрібна додатна ціла сума."
  end

  def list
    @bus.subscriptions.each do |event, ids|
      puts "#{event} — ID підписників: #{ids.empty? ? 'немає' : ids.join(', ')}"
    end
  end

  def remove
    list
    id = Integer(ask("ID підписника події order"), 10, exception: false)
    if @bus.unsubscribe(:order, id)
      puts "Підписку №#{id} скасовано."
    else
      puts "Такого ID для order немає."
    end
  end

  def add
    id = @bus.subscribe(:order) { |data| puts "Журнал №#{id} — #{data[:text]}, #{data[:amount]} грн." }
    puts "Новий підписник події order отримав ID #{id}."
  end

  def statistics
    puts "Подія      | Опубліковано | Успішних викликів | Помилок | Відхилено"
    puts "-" * 66
    @bus.stats_by_event.merge("Разом" => @bus.stats).each do |event, row|
      puts format("%-10s | %12d | %17d | %7d | %9d", event, *row.values_at(*EventBus::COUNTERS))
    end
  end

  def run
    loop do
      puts "\nEVENTBUS • ОБРОБКА ПОДІЙ"
      puts "1 Замовлення          2 Зупинка middleware   3 Помилка підписника"
      puts "4 Ліміт сповіщень     5 Список підписок      6 Відписатися від order"
      puts "7 Статистика          8 Додати підписника    0 Вихід"
      case ask("Вибір")
      when "1" then order
      when "2" then @bus.publish(:order, { text: " замовлення ", amount: 500, blocked: true })
      when "3" then @bus.publish(:demo, { text: "  подію отримано  " })
      when "4"
        puts "Ліміт для notice — 3 публікації за весь сеанс."
        4.times do |i|
          ok = @bus.publish(:notice, { text: " повідомлення #{i + 1} " })
          puts "Спроба #{i + 1} — ліміт вичерпано." unless ok
        end
      when "5" then list
      when "6" then remove
      when "7" then statistics
      when "8" then add
      when "0" then break
      else puts "Введіть число від 0 до 8."
      end
    end
  rescue EOFError, Interrupt
    puts "\nРоботу завершено."
  end
end

Console.new.run if __FILE__ == $PROGRAM_NAME
