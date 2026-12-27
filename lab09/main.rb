# frozen_string_literal: true

require "io/console"
require_relative "validator"

STDIN.set_encoding("UTF-8")
STDOUT.set_encoding("UTF-8")

class Console
  # Вигадані дані для перевірки всіх сценаріїв.
  USERS = [
    { name: "Kira", age: 20, email: "kira@example.org", password: "DemoCode7", parent_email: "family@example.org" },
    { name: "Іван", age: 19, email: "ivan@example.org", password: "Приклад8" },
    { name: "Al", age: 17, email: "al@", password: "abc", parent_email: "wrong" },
    { name: "Марія", age: 21, email: "maria@example.org", password: "Example5" }
  ].each(&:freeze).freeze

  # Proc формує текст лише з назв полів та помилок. Значення пароля не друкується.
  FORMAT_RESULT = Proc.new do |errors|
    errors.map do |field, messages|
      details = messages.empty? ? "OK" : messages.join("\n    • ")
      "  #{field}: #{details}"
    end.join("\n")
  end

  def ask(label, secret: false)
    print "#{label}: "
    if secret && STDIN.tty?
      line = STDIN.noecho(&:gets)
      puts
    else
      line = STDIN.gets
    end
    raise EOFError unless line
    text = line.scrub.chomp
    secret ? text : text.strip
  end

  def read_user
    name = ask("Ім’я")
    text = ask("Вік")
    age = text.match?(/\A-?[0-9]+\z/) ? Integer(text, 10) : nil
    email = ask("Email")
    password = ask("Навчальний пароль (введення приховано)", secret: true)
    user = { name: name, age: age, email: email, password: password }
    user[:parent_email] = ask("Email одного з батьків") if age.is_a?(Integer) && age < 21
    user
  end

  def report(users)
    lines = ["РЕЗУЛЬТАТИ ПЕРЕВІРКИ"]
    valid = 0
    count = 0
    Validator.process_users(users) do |user|
      errors = Validator.validate_user(user, Validator::RULES)
      number = errors.values.sum(&:length)
      valid += 1 if number.zero?
      count += number
      label = user[:name].empty? ? "(без імені)" : user[:name]
      state = number.zero? ? "успішно" : "помилок: #{number}"
      lines << "#{label} (вік: #{user[:age] || 'невідомий'}) — #{state}"
      lines << FORMAT_RESULT.call(errors)
    end
    lines << "Усього: #{users.size} | Успішно: #{valid} | З помилками: #{users.size - valid} | Помилок: #{count}"
    @last_report = lines.join("\n")
    puts @last_report
  end

  def custom_rules
    text = ask("Мінімальна довжина рядка")
    unless text.match?(/\A[0-9]+\z/)
      return puts "Введіть невід’ємне ціле число."
    end
    rules = [Validator.create_min_length_validator(Integer(text, 10))]
    rules << Validator::DIGIT if ask("Вимагати цифру? (так/ні)") == "так"
    rules << Validator::UPPER if ask("Вимагати велику літеру? (так/ні)") == "так"
    value = ask("Тестовий рядок")
    errors = Validator.validate(value, rules)
    puts "Правил: #{rules.size} | Помилок: #{errors.size}"
    puts errors.empty? ? "Усі умови виконано." : errors
  end

  def save_report
    return puts "Спочатку перевірте користувачів через пункт 1 або 2." unless @last_report

    File.write(File.join(__dir__, "report.txt"), @last_report + "\n", encoding: "UTF-8")
    puts "Звіт збережено у report.txt без паролів та адрес електронної пошти."
  rescue SystemCallError, IOError
    puts "Не вдалося записати звіт. Перевірте доступ до папки."
  end

  def run
    loop do
      puts "\nПЕРЕВІРКА ДАНИХ КОРИСТУВАЧІВ"
      puts "1 — Перевірити чотири приклади"
      puts "2 — Ввести дані користувача"
      puts "3 — Створити й поєднати правила для рядка"
      puts "4 — Зберегти останню перевірку користувачів"
      puts "0 — Вихід"
      case ask("Вибір")
      when "1" then report(USERS)
      when "2" then report([read_user])
      when "3" then custom_rules
      when "4" then save_report
      when "0" then break
      else puts "Виберіть число від 0 до 4."
      end
    end
  rescue EOFError, Interrupt
    puts "\nРоботу завершено."
  end
end

Console.new.run if __FILE__ == $PROGRAM_NAME
