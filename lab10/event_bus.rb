# frozen_string_literal: true

# Лічильник зберігається між викликами однієї й тієї самої лямбди.
def create_rate_limiter(limit)
  unless limit.is_a?(Integer) && limit >= 0
    raise ArgumentError, "Ліміт має бути невід’ємним цілим числом."
  end

  count = 0
  lambda do |_payload = nil|
    next false if count >= limit

    count += 1
    true
  end
end

class EventBus
  COUNTERS = %i[published successful_calls errors rejected].freeze

  def initialize
    @next_id = 0
    @subscriptions = {}
    @filters = {}
    @middleware = []
    @counters = {}
    @error_handler = nil
  end

  def subscribe(event, &block)
    raise ArgumentError, "Потрібен блок обробника." unless block

    @next_id += 1
    @subscriptions[event] ||= {}
    @subscriptions[event][@next_id] = block
    @next_id
  end

  def unsubscribe(event, id)
    !@subscriptions.fetch(event, {}).delete(id).nil?
  end

  def subscriptions
    @subscriptions.transform_values(&:keys)
  end

  def use(middleware)
    raise ArgumentError, "Очікується Proc або Lambda." unless middleware.is_a?(Proc)
    @middleware << middleware
    self
  end

  def add_filter(event, predicate)
    unless predicate.is_a?(Proc) && predicate.lambda?
      raise ArgumentError, "Фільтр має бути лямбдою."
    end
    (@filters[event] ||= []) << predicate
    self
  end

  def on_error(&block)
    raise ArgumentError, "Потрібен блок для обробки помилок." unless block
    @error_handler = block
  end

  def publish(event, payload)
    counts = @counters[event] ||= COUNTERS.to_h { |key| [key, 0] }
    # Підписки, змінені під час обробки, діють із наступної публікації.
    handlers = @subscriptions.fetch(event, {}).dup
    delivered = false
    begin
      if @filters.fetch(event, []).all? { |filter| filter.call(payload) }
        finish = lambda do |data|
          delivered = true
          counts[:published] += 1
          handlers.each do |id, handler|
            begin
              handler.call(data)
              counts[:successful_calls] += 1
            rescue StandardError => e
              notify_error(event, e, id, counts)
            end
          end
        end
        # Збираємо ланцюжок з кінця, тому перший middleware запускається першим.
        chain = finish
        @middleware.reverse_each do |middleware|
          chain = wrap(middleware, chain)
        end
        chain.call(payload)
      end
    rescue StandardError => e
      # Помилка фільтра чи middleware не має ID підписника.
      notify_error(event, e, nil, counts)
    end
    counts[:rejected] += 1 unless delivered
    delivered
  end

  def stats
    totals = {}
    COUNTERS.each do |key|
      totals[key] = @counters.values.sum { |row| row[key] }
    end
    totals
  end

  def stats_by_event
    @counters.transform_values(&:dup)
  end

  private

  def wrap(middleware, following)
    lambda do |payload|
      forwarded = false
      next_handler = lambda do |data = payload|
        next if forwarded
        forwarded = true
        following.call(data)
      end
      middleware.call(payload, next_handler)
    end
  end

  def notify_error(event, error, id, counts)
    counts[:errors] += 1
    @error_handler&.call(event, error, id)
  rescue StandardError
    # Навіть збій самого on_error не повинен зупинити інших підписників.
    counts[:errors] += 1
  end
end
