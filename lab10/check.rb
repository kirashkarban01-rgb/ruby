require_relative "event_bus"

def check(title, result)
  raise "Збій: #{title}" unless result
  puts "OK  #{title}"
end

bus = EventBus.new
trace = []
a = bus.subscribe(:a) { |x| trace << [:first, x] }
b = bus.subscribe(:a) { |x| trace << [:second, x] }
c = bus.subscribe(:b) { |x| trace << [:other, x] }
check("Унікальні ID", [a, b, c].uniq.size == 3)
bus.use(Proc.new { |x, forward| forward.call(x + 2) })
bus.use(->(x, forward) { forward.call(x * 3) })
bus.publish(:a, 1)
check("Порядок middleware і передача даних", trace.first == [:first, 9])
check("Порядок підписників та ізоляція подій", trace == [[:first, 9], [:second, 9]])
check("Відписка за подією та ID", !bus.unsubscribe(:b, a) && bus.unsubscribe(:a, a) && !bus.unsubscribe(:a, a))
trace.clear
bus.publish(:a, 2)
check("Видалений підписник не викликається", trace == [[:second, 12]])
bus.add_filter(:a, ->(x) { x > 0 })
bus.add_filter(:a, ->(x) { x < 5 })
check("Два фільтри", !bus.publish(:a, 0) && !bus.publish(:a, 5) && bus.publish(:a, 3))
bus.use(->(_x, _forward) { true })
check("Зупинка без next_handler", !bus.publish(:b, 1) && trace.size == 2)
check("Загальна статистика", bus.stats == {published: 3, successful_calls: 4, errors: 0, rejected: 3})
check("Статистика окремих подій", bus.stats_by_event[:a][:rejected] == 2 && bus.stats_by_event[:b][:rejected] == 1)

demo = EventBus.new
errors = []
demo.on_error { |event, error, id| errors << [event, error.class, id] }
bad = demo.subscribe(:test) { raise ArgumentError, "Тест" }
demo.subscribe(:test) { |x| trace << x }
demo.publish(:test, :ok)
check("on_error отримує подію, виняток та ID", errors == [[:test, ArgumentError, bad]])
check("Обробка триває після помилки", trace.last == :ok && demo.stats[:successful_calls] == 1 && demo.stats[:errors] == 1)

limited = EventBus.new
limited.add_filter(:notice, create_rate_limiter(3))
check("Ліміт за весь сеанс", 5.times.map { limited.publish(:notice, {}) } == [true, true, true, false, false])
check("Нульовий ліміт", !create_rate_limiter(0).call)
check("Незалежне замикання", create_rate_limiter(1).call && !limited.publish(:notice, {}))
