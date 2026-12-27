require "json"
require "date"
require "tempfile"

class ExpenseTracker
  class Error < StandardError; end
  CATEGORIES = %w[food transport study entertainment other].freeze
  attr_reader :records

  def initialize(path = File.join(__dir__, "expenses.json"))
    @path = path
    @records = File.exist?(path) ? read_records(path) : []
  end

  def self.date(value)
    valid = value.is_a?(String) && value.match?(/\A[0-9]{4}-[0-9]{2}-[0-9]{2}\z/)
    if valid
      year, month, day = value.split("-").map(&:to_i)
      return value if year.positive? && Date.valid_date?(year, month, day, Date::GREGORIAN)
    end
    raise Error, "Потрібна реальна дата у форматі YYYY-MM-DD."
  end

  def self.category(value)
    raise Error, "Допустимі категорії: #{CATEGORIES.join(', ')}." unless CATEGORIES.include?(value)
    value
  end

  def add(date, amount, category, description)
    id = (@records.map { |r| r["id"] }.max || 0) + 1
    row = validate("id" => id, "date" => date, "amount_in_kopecks" => amount,
                   "category" => category, "description" => description)
    save(@records + [row])
    id
  end

  def delete(id)
    remaining = @records.reject { |r| r["id"] == id }
    raise Error, "Запису з таким ID немає." if remaining.size == @records.size
    save(remaining)
  end

  # Спочатку перевіряємо весь імпорт. За наявності помилки нічого не додаємо.
  def import(path)
    incoming = read_records(path)
    conflicts = incoming.map { |r| r["id"] } & @records.map { |r| r["id"] }
    raise Error, "Уже існують ID: #{conflicts.join(', ')}. Імпорт скасовано." unless conflicts.empty?
    save(@records + incoming) unless incoming.empty?
    incoming.size
  end

  def filter(category, first, last)
    self.class.category(category) if category
    self.class.date(first) if first
    self.class.date(last) if last
    raise Error, "Початок періоду пізніший за кінець." if first && last && first > last
    @records.select do |r|
      (!category || category == r["category"]) &&
        (!first || r["date"] >= first) && (!last || r["date"] <= last)
    end
  end

  private

  def validate(row)
    raise Error, "Очікується об’єкт витрати." unless row.is_a?(Hash)
    %w[id amount_in_kopecks].each do |key|
      value = row[key]
      raise Error, "#{key} має бути додатним цілим числом." unless value.is_a?(Integer) && value.positive?
    end
    self.class.date(row["date"])
    self.class.category(row["category"])
    text = row["description"]
    unless text.is_a?(String) && text.strip.size.between?(1, 200)
      raise Error, "Опис має містити від 1 до 200 символів без крайніх пробілів."
    end
    row.merge("description" => text.strip)
  end

  def read_records(path)
    raw = File.read(path, encoding: "UTF-8")
    raise Error, "Файл порожній. Для порожнього списку використайте []." if raw.strip.empty?
    raise Error, "Файл має бути у кодуванні UTF-8." unless raw.valid_encoding?
    rows = JSON.parse(raw)
    raise Error, "Файл має містити JSON-масив витрат." unless rows.is_a?(Array)
    seen = {}
    rows.map.with_index(1) do |row, i|
      item = validate(row)
      id = item["id"]
      raise Error, "Повторний ID #{id}." if seen[id]
      seen[id] = true
      item
    rescue Error => e
      raise Error, "Запис №#{i}. #{e.message}"
    end
  rescue JSON::ParserError
    raise Error, "Некоректний формат JSON."
  rescue SystemCallError, IOError, ArgumentError, EncodingError => e
    raise Error, "Не вдалося прочитати файл (#{e.class}). Перевірте шлях і доступ."
  end

  # Замінюємо основний файл лише після повного запису тимчасового.
  def save(rows)
    Tempfile.create(["expenses-", ".tmp"], File.dirname(@path)) do |file|
      file.binmode
      file.write(JSON.pretty_generate(rows))
      file.flush
      file.fsync
      file.close
      File.rename(file.path, @path)
    end
    @records = rows
  rescue SystemCallError, IOError, JSON::GeneratorError => e
    raise Error, "Запис не вдався (#{e.class}). Зміни скасовано."
  end
end
