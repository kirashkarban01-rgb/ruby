require "json"

module Inventory
  module Loader
    def self.load(path)
      rows = parse(read(path))
      raise DataError, "Потрібен масив товарів JSON." unless rows.is_a?(Array)

      rows.map.with_index(1) do |row, index|
        Product.new(row)
      rescue DataError => e
        raise DataError, "Запис №#{index}. #{e.message}"
      end
    end

    def self.read(path)
      File.read(path, encoding: "UTF-8")
    rescue Errno::ENOENT
      raise ReadError, "Файл не знайдено — #{path}"
    rescue Errno::EACCES, Errno::EPERM
      raise ReadError, "Немає доступу до #{path}"
    rescue SystemCallError, IOError => e
      raise ReadError, "Не вдалося прочитати #{path} (#{e.class})."
    end

    def self.parse(text)
      raise DataError, "Некоректне кодування UTF-8." unless text.valid_encoding?
      JSON.parse(text)
    rescue JSON::ParserError
      raise DataError, "Некоректний JSON."
    end
  end
end
