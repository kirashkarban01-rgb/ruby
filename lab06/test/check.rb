require "open3"
require "rbconfig"

root = File.expand_path("..", __dir__)
cases = [
  [[], 0, "Позицій: 6 | Одиниць: 26 | Разом: 5474.47 грн"],
  [["--category", "техніка"], 0, "3398.00 грн"],
  [["--low", "3", "--sort"], 0, "1645.97 грн"],
  [["--category", "Книги", "--low", "0"], 0, "Товарів немає"],
  [["data/empty.json"], 0, "0.00 грн"],
  [["data/broken.json"], 2, "Некоректний JSON"],
  [["data/invalid.json"], 2, "quantity"],
  [["data/missing_field.json"], 2, "Відсутнє поле"],
  [["data/absent.json"], 3, "Файл не знайдено"],
  [["--low", "-1"], 1, "Помилка параметрів"]
]
cases.each do |args, code, message|
  out, err, status = Open3.capture3(RbConfig.ruby, "bin/report.rb", *args, chdir: root)
  result, unused = code.zero? ? [out, err] : [err, out]
  result.force_encoding("UTF-8")
  raise "Збій: #{args.inspect} #{err}" unless status.exitstatus == code && unused.empty? && result.include?(message)
  if args.include?("--sort")
    raise "Помилка сортування" unless result.index("Клавіатура") < result.index("Ручка")
  end
  puts "OK  #{args.empty? ? 'Основний звіт' : args.join(' ')}  (код #{code})"
end
puts "Успішних перевірок: #{cases.size}"
