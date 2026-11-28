module ReadModels
  class Consumer
    QUEUE = "psiline.read_model"

    def initialize(url: ENV.fetch("RABBITMQ_URL"))
      @url = url
    end

    def run
      connection = Bunny.new(@url)
      connection.start
      channel = connection.create_channel
      channel.prefetch(10)
      queue = channel.queue(QUEUE, durable: true, passive: true)

      %w[INT TERM].each { |signal| Signal.trap(signal) { connection.close } }
      queue.subscribe(manual_ack: true, block: true) do |delivery, _properties, body|
        ReadModels::ConsultaProjector.call(JSON.parse(body))
        channel.ack(delivery.delivery_tag)
      rescue JSON::ParserError, ArgumentError, ActiveRecord::RecordInvalid => error
        Rails.logger.error("read_model rejected: #{error.class}: #{error.message}")
        channel.reject(delivery.delivery_tag, false)
      rescue StandardError => error
        Rails.logger.error("read_model retry: #{error.class}: #{error.message}")
        channel.reject(delivery.delivery_tag, true)
      end
    end
  end
end
