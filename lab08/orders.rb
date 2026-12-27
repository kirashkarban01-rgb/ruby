# frozen_string_literal: true

module Shop
  # Навчальні дані. Суми вказано у гривнях.
  ORDERS = [
    { id: 1, customer: "Kira",  amount: 1200, status: "paid",      category: "books" },
    { id: 2, customer: "Ivan",  amount: 2400, status: "paid",      category: "electronics" },
    { id: 3, customer: "Maria", amount: 1000, status: "pending",   category: "clothing" },
    { id: 4, customer: "Oleg",  amount:  450, status: "cancelled", category: "books" },
    { id: 5, customer: "Kira",  amount:  800, status: "paid",      category: "electronics" },
    { id: 6, customer: "Maria", amount:  350, status: "paid",      category: "books" },
    { id: 7, customer: "Ivan",  amount: 1500, status: "pending",   category: "electronics" },
    { id: 8, customer: "Oleg",  amount: 1250, status: "paid",      category: "clothing" },
    { id: 9, customer: "Kira",  amount:  600, status: "cancelled", category: "clothing" }
  ].each(&:freeze).freeze

  # Кожна лямбда повертає відсоток знижки для одного замовлення.
  RULES = {
    "Понад 1000 грн — 10%" => ->(o) { o[:amount] > 1000 ? 10 : 0 },
    "Книги — 5%" => ->(o) { o[:category] == "books" ? 5 : 0 },
    "Електроніка — 15%" => ->(o) { o[:category] == "electronics" ? 15 : 0 }
  }.freeze

  def filter_orders(orders, &condition)
    raise ArgumentError, "Потрібна умова фільтрації." unless condition
    orders.select(&condition)
  end

  def apply_discount(order, rule)
    percent = rule.call(order)
    # Спочатку рахуємо точну суму, потім округлюємо до копійок.
    kopecks = (order[:amount].to_s.to_r * (100 - percent)).round
    order.merge(amount: Rational(kopecks, 100))
  end

  def best_discount(order)
    RULES.values.map { |rule| apply_discount(order, rule) }.min_by { |o| o[:amount] }
  end

  def process_orders(orders, operation)
    orders.map { |order| operation.call(order) }
  end

  def statistics(orders)
    paid = filter_orders(orders) { |o| o[:status] == "paid" }
    amounts = paid.map { |o| o[:amount].to_s.to_r }
    total = amounts.reduce(0, :+)
    average = paid.empty? ? 0 : total.to_r / paid.size
    { count: orders.size, paid: paid.size, total: total, average: average }
  end

  def money(value)
    cents = (value.to_s.to_r * 100).round
    format("%d.%02d", cents / 100, cents % 100)
  end

  module_function :filter_orders, :apply_discount, :best_discount, :process_orders, :statistics, :money

  DESCRIPTION = Proc.new do |o|
    "№#{o[:id]} | #{o[:customer]} | #{o[:category]} | #{money(o[:amount])} грн | #{o[:status]}"
  end
end
