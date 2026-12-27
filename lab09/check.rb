require_relative "main"

def check(title, result)
  raise "Збій: #{title}" unless result
  puts "OK  #{title}"
end

v = Validator
rules = v::RULES
users = Console::USERS
original = users.map(&:dup)
check("Ім’я від 3 до 30 символів", [3, 30].all? { |n| v::NAME.call("я" * n).nil? })
check("Ім’я за межами діапазону", [2, 31].all? { |n| v::NAME.call("я" * n) })
check("Вік 18 і 100 років", [18, 100].all? { |n| v::AGE.call(n).nil? })
check("Некоректний вік", [17, 101, 19.5, "21", nil].all? { |n| v::AGE.call(n) })
check("Формат email", !v::EMAIL.call("abc@example.org") && v::EMAIL.call("abc@"))
check("Три помилки пароля одночасно", v.validate("abc", rules[:password]).size == 3)
check("Велика українська літера та цифра", v.validate("Приклад8", rules[:password]).empty?)
short = v.create_min_length_validator(3)
long = v.create_min_length_validator(6)
check("Незалежні замикання", short.lambda? && short.call("abc").nil? && long.call("abc"))
check("Власне правило", v.validate("abc", [short, ->(s) { "Немає !" unless s.end_with?("!") }]) == ["Немає !"])
check("У 20 років потрібен parent_email", v.validate_user({age: 20}, rules)[:parent_email].size == 1)
check("У 21 рік parent_email не потрібен", v.validate_user(users.last, rules).values.all?(&:empty?))
results = v.process_users(users) { |user| v.validate_user(user, rules).values.sum(&:length) }
check("Перевірка всіх користувачів", results == [0, 1, 7, 0])
check("Початкові дані та правила без змін", original == users && !rules.key?(:parent_email))
