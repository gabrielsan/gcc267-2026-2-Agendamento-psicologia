class ConsultaProjection < ApplicationRecord
  self.table_name = "consulta_projections"

  validates :consulta_id, :status, :saga_status, presence: true
  validates :last_event_id, uniqueness: true, allow_nil: true
end

class ReadModelEvent < ApplicationRecord
  self.table_name = "read_model_events"
end
