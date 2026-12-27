ENV["BUNDLE_GEMFILE"] ||= File.expand_path("../Gemfile", __dir__)
require "bundler/setup"
require "optparse"
require_relative "../lib/inventory"

STDOUT.set_encoding("UTF-8")
STDERR.set_encoding("UTF-8")
ARGV.map! { |arg| arg.dup.force_encoding("UTF-8").scrub }
options = {}
parser = OptionParser.new do |opts|
  opts.banner = "Запуск: bundle exec ruby bin/report.rb [файл.json] [параметри]"
  opts.on("--category NAME", "Вибрати категорію") do |name|
    raise OptionParser::InvalidArgument, "--category" if name.strip.empty?
    options[:category] = name.strip
  end
  opts.on("--low N", "Залишок від 0 до N включно") do |n|
    raise OptionParser::InvalidArgument, "--low" unless n.match?(/\A[0-9]+\z/)
    options[:low] = Integer(n, 10)
  end
  opts.on("--sort", "Спочатку найдорожчі запаси") { options[:sort] = true }
  opts.on("-h", "--help", "Довідка") { puts opts; exit 0 }
end

begin
  parser.parse!(ARGV)
  raise OptionParser::InvalidArgument, "Укажіть лише один файл." if ARGV.size > 1
  path = ARGV.first || File.expand_path("../data/products.json", __dir__)
  products = Inventory::Loader.load(path)
  report = Inventory::Report.render(products, **options)
rescue OptionParser::ParseError => e
  warn "Помилка параметрів: #{e.message}"
  warn parser
  exit 1
rescue Inventory::ReadError => e
  warn "Помилка читання: #{e.message}"
  exit 3
rescue Inventory::DataError => e
  warn "Помилка даних: #{e.message}"
  exit 2
else
  puts report
end
