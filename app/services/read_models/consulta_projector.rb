module ReadModels
  class ConsultaProjector
    TYPES = Messaging::OutboxEvent::TYPES.freeze

    def self.call(event)
      new(event).call
    end

    def initialize(event)
      @event = event.stringify_keys
      @data = (@event["data"] || {}).stringify_keys
    end

    def call
      raise ArgumentError, "unsupported event type" unless TYPES.include?(@event.fetch("event_type"))

      ConsultaProjection.transaction do
        inserted = ReadModelEvent.insert_all(
          [{ event_id: @event.fetch("event_id"), event_type: @event.fetch("event_type"), created_at: Time.current, updated_at: Time.current }],
          unique_by: :event_id
        )
        return ConsultaProjection.find_by(consulta_id: @event.fetch("consulta_id")) if inserted.rows.empty?

        projection = ConsultaProjection.lock.find_or_initialize_by(consulta_id: @event.fetch("consulta_id"))

        apply(projection)
        projection.last_event_id = @event.fetch("event_id")
        projection.last_occurred_at = Time.iso8601(@event.fetch("occurred_at"))
        projection.save!
        projection
      end
    end

    private

    def apply(projection)
      values = {}
      values[:paciente_nome] = @data.dig("paciente", "nome") || @data["paciente_nome"] if @data.key?("paciente") || @data.key?("paciente_nome")
      values[:paciente_email] = @data.dig("paciente", "email") || @data["paciente_email"] if @data.key?("paciente") || @data.key?("paciente_email")
      values[:paciente_telefone] = @data.dig("paciente", "telefone") || @data["paciente_telefone"] if @data.key?("paciente") || @data.key?("paciente_telefone")
      values[:estagiario_id] = @data["estagiario_id"] if @data.key?("estagiario_id")
      values[:professor_id] = @data["professor_id"] if @data.key?("professor_id")
      values[:inicio] = parse_time(@data["inicio"]) if @data.key?("inicio")
      values[:fim] = parse_time(@data["fim"]) if @data.key?("fim")
      values[:sala] = @data["sala"] if @data.key?("sala")
      projection.assign_attributes(values)

      case @event.fetch("event_type")
      when "consulta.reserva_criada"
        projection.status = @data["status"] || "pendente_triagem"
        projection.saga_status = "aguardando_triagem"
      when "triagem.aprovada"
        projection.status = "agendada"
        projection.saga_status = "triagem_aprovada"
        projection.motivo_codigo = projection.motivo_detalhe = nil
      when "triagem.reprovada"
        projection.status = "cancelada"
        projection.saga_status = "compensada"
        projection.motivo_codigo = @data["motivo_codigo"] || @data["motivo"]
        projection.motivo_detalhe = @data["motivo_detalhe"]
      when "consulta.reserva_confirmada"
        projection.status = "confirmada"
        projection.saga_status = "confirmada"
      when "consulta.reserva_cancelada"
        projection.status = "cancelada"
        projection.saga_status = "cancelada"
        projection.motivo_detalhe = @data["motivo"] if @data["motivo"]
      end
    end

    def parse_time(value)
      value && Time.iso8601(value)
    end
  end
end
