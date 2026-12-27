require "terminal-table"

module Inventory
  module MoneyFormat
    def money(kopecks)
      format("%d.%02d", kopecks / 100, kopecks % 100)
    end
  end

  module Report
    extend MoneyFormat

    def self.render(products, category: nil, low: nil, sort: false)
      items = products
      if category
        items = items.select { |p| p.category.downcase == category.downcase }
      end
      items = items.select { |p| p.quantity <= low } if low
      items = items.sort_by { |p| [-p.value, p.name] } if sort

      lines = [Inventory::TITLE, Inventory.description]
      lines << "Категорія — #{category}" if category
      lines << "Залишок до #{low} шт. включно" if low
      lines << "За спаданням вартості запасів" if sort
      if items.empty?
        lines << "Товарів немає."
      else
        rows = items.map do |p|
          [p.name, p.category, p.quantity, money(p.price_in_kopecks), money(p.value)]
        end
        headings = ["Товар", "Категорія", "К-сть", "Ціна, грн", "Сума, грн"]
        table = Terminal::Table.new(headings: headings, rows: rows)
        (2..4).each { |i| table.align_column(i, :right) }
        lines << table.to_s
      end
      lines << "Позицій: #{items.size} | Одиниць: #{items.sum(&:quantity)} | Разом: #{money(items.sum(&:value))} грн"
      lines.join("\n")
    end
  end
end
