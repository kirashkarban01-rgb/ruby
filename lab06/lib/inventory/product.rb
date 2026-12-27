module Inventory
  class Product
    attr_reader :name, :category, :quantity, :price_in_kopecks

    def initialize(row)
      raise DataError, "Очікується об’єкт товару." unless row.is_a?(Hash)

      @name = text(row.fetch("name"), "name")
      @category = text(row.fetch("category"), "category")
      @quantity = number(row.fetch("quantity"), "quantity")
      @price_in_kopecks = number(row.fetch("price_in_kopecks"), "price_in_kopecks")
    rescue KeyError => e
      raise DataError, "Відсутнє поле #{e.key}."
    end

    def value
      quantity * price_in_kopecks
    end

    private

    def text(value, field)
      unless value.is_a?(String) && !value.strip.empty? && !value.match?(/[[:cntrl:]]/)
        raise DataError, "#{field} має бути непорожнім текстом без керівних символів."
      end
      value.strip
    end

    def number(value, field)
      unless value.is_a?(Integer) && value >= 0
        raise DataError, "#{field} має бути цілим числом від 0."
      end
      value
    end
  end
end
