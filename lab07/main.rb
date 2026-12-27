require_relative "journal"

STDIN.set_encoding("UTF-8")
STDOUT.set_encoding("UTF-8")
STDERR.set_encoding("UTF-8")

class Console
  def initialize(journal)
    @journal = journal
  end

  def run
    loop do
      puts "\nУСПІШНІСТЬ СТУДЕНТІВ  |  Оцінок: #{@journal.entries.size}"
      puts "1 Усі оцінки         2 Середні бали студентів    3 Найвищий і найнижчий"
      puts "4 Бали за предметами 5 Пошук за іменем           6 Зберегти звіт"
      puts "7 Додати оцінку      8 Редагувати оцінку         9 Видалити оцінку"
      puts "0 Вихід"
      choice = ask("Вибір")
      break if choice == "0"
      if @journal.entries.empty? && %w[1 2 3 4 5 8 9].include?(choice)
        puts "Оцінок немає. Виберіть 7, щоб додати першу."
        next
      end

      case choice
      when "1" then puts @journal.table
      when "2" then puts "Середні бали студентів", @journal.summary(:name)
      when "3" then puts @journal.extremes
      when "4" then puts "Середні бали за предметами", @journal.summary(:subject)
      when "5" then search
      when "6" then save_report
      when "7" then add
      when "8" then edit
      when "9" then delete
      else puts "Невідома команда. Виберіть число від 0 до 9."
      end
    rescue Journal::Error => e
      puts "Помилка! #{e.message}"
    rescue SystemCallError, IOError => e
      puts "Не вдалося записати файл (#{e.class}). Перевірте доступ до папки."
    end
  end

  private

  def ask(prompt)
    print "#{prompt}: "
    input = STDIN.gets
    raise EOFError unless input
    raise Journal::Error, "Некоректне кодування." unless input.valid_encoding?
    input.strip
  end

  def search
    rows = @journal.search(ask("Ім’я або його частина"))
    return puts "Студента не знайдено." if rows.empty?
    puts @journal.table(rows)
  end

  def save_report
    text = @journal.report
    File.write(File.join(__dir__, "report.txt"), text + "\n", encoding: "UTF-8")
    puts text, "Звіт збережено у report.txt."
  end

  def add
    name = ask("Ім’я")
    subject = ask("Предмет")
    grade = ask("Оцінка (0–100)")
    @journal.add(Journal.entry(name, subject, grade))
    puts "Оцінку додано до CSV."
  end

  def choose_index
    puts @journal.table
    text = ask("Номер запису")
    unless text.match?(/\A[0-9]+\z/) && text.to_i.between?(1, @journal.entries.size)
      raise Journal::Error, "Такого номера немає."
    end
    text.to_i - 1
  end

  def edit
    index = choose_index
    old = @journal.entries[index]
    grade = ask("Нова оцінка для #{old.name} з предмета #{old.subject} (0–100)")
    @journal.edit(index, Journal.entry(old.name, old.subject, grade))
    puts "Оцінку змінено з #{old.grade} на #{@journal.entries[index].grade}. CSV оновлено."
  end

  def delete
    index = choose_index
    old = @journal.entries[index]
    answer = ask("Видалити запис #{old.name}, #{old.subject}, #{old.grade}? (так/ні)")
    return puts "Видалення скасовано." unless answer.downcase == "так"
    @journal.delete(index)
    puts "Запис видалено з CSV."
  end
end

if __FILE__ == $PROGRAM_NAME
  path = File.join(__dir__, "students.csv")
  begin
    exists = File.exist?(path)
    journal = Journal.new(path)
    puts "Файл відсутній. Його буде створено після додавання оцінки." unless exists
    puts "Файл не містить оцінок." if exists && journal.entries.empty?
    Console.new(journal).run
  rescue Journal::Error, SystemCallError, IOError => e
    warn "Не вдалося завантажити students.csv. #{e.message} Виправте файл і повторіть запуск."
    exit 1
  rescue EOFError, Interrupt
    puts "\nРоботу завершено."
  end
end
