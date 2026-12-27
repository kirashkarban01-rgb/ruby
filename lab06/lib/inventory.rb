module Inventory
  TITLE = "Облік товарів".freeze

  def self.description
    "Звіт про товари та вартість запасів"
  end

  class Error < StandardError; end
  class ReadError < Error; end
  class DataError < Error; end
end

require_relative "inventory/product"
require_relative "inventory/loader"
require_relative "inventory/report"
