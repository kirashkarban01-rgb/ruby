# frozen_string_literal: true

module Validator
  module_function

  # Кожна лямбда повертає nil у разі успіху або повідомлення про помилку.
  def create_min_length_validator(length)
    unless length.is_a?(Integer) && length >= 0
      raise ArgumentError, "Мінімальна довжина має бути невід’ємним цілим числом."
    end

    # Замикання зберігає власне значення length для кожного правила.
    lambda do |value|
      "Потрібно щонайменше #{length} символів." unless value.is_a?(String) && value.length >= length
    end
  end

  def validate(value, rules)
    rules.map { |rule| rule.call(value) }.compact
  end

  NAME = lambda do |value|
    unless value.is_a?(String) && value.strip.length.between?(3, 30)
      "Ім’я має містити від 3 до 30 символів."
    end
  end
  AGE = lambda do |value|
    unless value.is_a?(Integer) && value.between?(18, 100)
      "Вік має бути цілим числом від 18 до 100."
    end
  end
  EMAIL = lambda do |value|
    pattern = /\A[^\s@.]+(?:\.[^\s@.]+)*@(?:[a-zA-Z0-9](?:[a-zA-Z0-9-]*[a-zA-Z0-9])?\.)+[a-zA-Z]{2,}\z/
    "Некоректний формат email." unless value.is_a?(String) && value.match?(pattern)
  end
  DIGIT = ->(v) { "Додайте хоча б одну цифру." unless v.is_a?(String) && v.match?(/[0-9]/) }
  UPPER = ->(v) { "Додайте велику літеру." unless v.is_a?(String) && v.match?(/\p{Lu}/) }
  PARENT = lambda do |v|
    if v.nil? || (v.is_a?(String) && v.strip.empty?)
      "До 21 року потрібна адреса одного з батьків."
    else
      EMAIL.call(v)
    end
  end

  RULES = {
    name: [NAME], age: [AGE], email: [EMAIL],
    password: [create_min_length_validator(8), DIGIT, UPPER]
  }.each_value(&:freeze).freeze

  def validate_user(user, validators)
    # Копія дозволяє додати умову для одного користувача без зміни спільних правил.
    fields = validators.dup
    age = user[:age]
    if age.is_a?(Integer) && age < 21
      fields[:parent_email] = Array(fields[:parent_email]) + [PARENT]
    end
    fields.each_with_object({}) do |(field, rules), errors|
      errors[field] = validate(user[field], rules)
    end
  end

  def process_users(users)
    users.map { |user| yield(user) }
  end
end
