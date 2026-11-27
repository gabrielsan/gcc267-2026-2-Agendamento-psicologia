require "rails_helper"

RSpec.describe ReadModels::ConsultaProjector do
  let(:consulta_id) { "consulta-42" }
  let(:base_data) do
    {
      "paciente" => { "nome" => "Maria", "email" => "maria@example.com", "telefone" => "31999999999" },
      "estagiario_id" => 7,
      "professor_id" => 3,
      "inicio" => "2026-12-01T13:00:00Z",
      "fim" => "2026-12-01T13:50:00Z",
      "sala" => "Sala 1",
      "status" => "pendente_triagem"
    }
  end

  def evento(tipo, data: base_data, event_id: SecureRandom.uuid)
    { "event_id" => event_id, "event_type" => tipo, "consulta_id" => consulta_id,
      "occurred_at" => "2026-11-27T12:00:00Z", "data" => data }
  end

  it "creates a pending projection from a reservation event" do
    described_class.call(evento("consulta.reserva_criada"))

    projection = ConsultaProjection.find_by!(consulta_id: consulta_id)
    expect(projection).to have_attributes(status: "pendente_triagem", saga_status: "aguardando_triagem",
      paciente_nome: "Maria", sala: "Sala 1")
  end

  it "updates the saga status and reason when triage is rejected" do
    described_class.call(evento("consulta.reserva_criada"))
    described_class.call(evento("triagem.reprovada",
      data: base_data.merge("motivo_codigo" => "SALA_INDISPONIVEL", "motivo_detalhe" => "Sala ocupada")))

    projection = ConsultaProjection.find_by!(consulta_id: consulta_id)
    expect(projection).to have_attributes(status: "cancelada", saga_status: "compensada",
      motivo_codigo: "SALA_INDISPONIVEL", motivo_detalhe: "Sala ocupada")
  end

  it "does not apply the same event twice" do
    event = evento("consulta.reserva_criada", event_id: "event-1")

    expect { described_class.call(event); described_class.call(evento("triagem.aprovada", event_id: "event-2")); described_class.call(event) }
      .to change(ConsultaProjection, :count).by(1)
    expect(ConsultaProjection.find_by!(consulta_id: consulta_id).saga_status).to eq("triagem_aprovada")
  end
end
