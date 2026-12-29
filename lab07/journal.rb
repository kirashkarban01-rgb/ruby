require "csv"
require "tempfile"

class Journal
  class Error < StandardError; end
  HEADERS = %w[name subject grade].freeze
  Entry = Struct.new(:name, :subject, :grade)
  attr_reader :entries

  def initialize(path)
    @path = path
    @entries = File.exist?(path) ? load_csv : []
  end

  def self.entry(name, subject, grade)
    name = name.to_s.strip
    subject = subject.to_s.strip
    grade = grade.to_s.strip
    if name.empty? || subject.empty? || [name, subject].any? { |s| s.match?(/[[:cntrl:]]/) }
      raise Error, "Ім’я та предмет мають бути непорожніми й займати один рядок."
    end
    unless grade.match?(/\A[0-9]+\z/) && grade.to_i <= 100
      raise Error, "Оцінка має бути цілим числом від 0 до 100."
    end
    Entry.new(name, subject, grade.to_i)
  end

  def add(entry)
    save(@entries + [entry])
  end

  def edit(index, entry)
    updated = @entries.dup
    updated.fetch(index)
    updated[index] = entry
    save(updated)
  end

  def delete(index)
    updated = @entries.dup
    updated.fetch(index)
    updated.delete_at(index)
    save(updated)
  end

  def search(query)
    raise Error, "Введіть ім’я або його частину." if query.empty?
    @entries.select { |e| e.name.downcase.include?(query.downcase) }
  end

  def averages(field)
    groups = @entries.group_by { |entry| entry[field] }
    averages = {}
    groups.each do |key, entries|
      total = entries.sum { |entry| entry.grade }
      # Округлюємо тільки для виведення, щоб правильно порівняти бали.
      averages[key] = Rational(total, entries.size)
    end
    averages
  end

  def summary(field)
    averages(field).sort.map { |key, avg| format("%-20s %6.2f", key, avg) }.join("\n")
  end

  def extremes
    scores = averages(:name)
    return "Оцінок немає." if scores.empty?
    low, high = scores.values.minmax
    [["Найвищий", high], ["Найнижчий", low]].map do |label, score|
      names = scores.select { |_, avg| avg == score }.keys.sort
      format("%s середній бал — %.2f (%s)", label, score, names.join(", "))
    end.join("\n")
  end

  def table(rows = @entries)
    header = format("%3s | %-20s | %-20s | %s", "№", "Студент", "Предмет", "Оцінка")
    lines = rows.map do |e|
      format("%3d | %-20s | %-20s | %3d", @entries.index { |item| item.equal?(e) } + 1,
             e.name, e.subject, e.grade)
    end
    [header, "-" * 57, *lines].join("\n")
  end

  def report
    return "Звіт про успішність студентів\nОцінок немає." if @entries.empty?
    ["ЗВІТ ПРО УСПІШНІСТЬ СТУДЕНТІВ",
     "Студентів: #{averages(:name).size} | Предметів: #{averages(:subject).size} | Оцінок: #{@entries.size}",
     table, "Середній бал кожного студента\n#{summary(:name)}", extremes,
     "Середній бал за предметами\n#{summary(:subject)}"].join("\n\n")
  end

  private

  def load_csv
    text = File.read(@path, encoding: "UTF-8")
    raise Error, "Очікується файл у кодуванні UTF-8." unless text.valid_encoding?
    text = text.delete_prefix("\uFEFF")
    return [] if text.strip.empty?

    rows = CSV.parse(text, skip_blanks: true)
    raise Error, "Перший рядок має бути name,subject,grade." unless rows.shift == HEADERS
    rows.map.with_index(2) do |row, i|
      raise Error, "Потрібно рівно три поля." unless row.size == 3
      Journal.entry(*row)
    rescue Error => e
      raise Error, "Запис CSV №#{i} (з урахуванням заголовка). #{e.message}"
    end
  rescue CSV::MalformedCSVError
    raise Error, "Порушено формат CSV. Перевірте лапки та роздільники."
  end

  def save(updated)
    # Оригінал замінюємо лише після успішного запису всіх рядків.
    Tempfile.create(["journal", ".tmp"], File.dirname(@path)) do |file|
      file.binmode
      csv = CSV.new(file)
      csv << HEADERS
      updated.each { |e| csv << e.to_a }
      file.flush
      file.fsync
      file.close
      File.rename(file.path, @path)
    end
    @entries = updated
  end
end
