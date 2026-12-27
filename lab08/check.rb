require_relative "orders"

def check(title, result)
  raise "Не пройдено: #{title}" unless result
  puts "OK  #{title}"
end

orders = Shop::ORDERS
original = orders.map(&:dup)
large, books, electronics = Shop::RULES.values
paid_books = Shop.filter_orders(orders) { |o| o[:status] == "paid" && o[:category] == "books" }
check("Фільтр за двома умовами", paid_books.map { |o| o[:id] } == [1, 6])
check("Рівно 1000 грн без знижки 10%", Shop.apply_discount(orders[2], large)[:amount] == 1000)
copy = Shop.apply_discount(orders[0], large)
check("Знижка 10% та окрема копія", copy[:amount] == 1080 && !copy.equal?(orders[0]))
check("Знижка 5% на книги", Shop.money(Shop.apply_discount(orders[5], books)[:amount]) == "332.50")
check("Знижка 15% на електроніку", Shop.apply_discount(orders[4], electronics)[:amount] == 680)
check("Найвигідніше правило без сумування", Shop.best_discount(orders[1])[:amount] == 2040)
check("Proc для всіх замовлень", Shop.process_orders(orders, proc { |o| o[:id] }) == (1..9).to_a)
check("Статистика", Shop.statistics(orders) == { count: 9, paid: 5, total: 6000, average: 1200 })
check("Без оплачених замовлень", Shop.statistics([orders[2]])[:average].zero?)
check("Початкові дані збережено", orders == original)
