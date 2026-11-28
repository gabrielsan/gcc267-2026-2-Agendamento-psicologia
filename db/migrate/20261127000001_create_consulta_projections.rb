class CreateConsultaProjections < ActiveRecord::Migration[7.1]
  def change
    create_table :consulta_projections do |t|
      t.string :consulta_id, null: false
      t.string :status, null: false
      t.string :saga_status, null: false
      t.string :paciente_nome
      t.string :paciente_email
      t.string :paciente_telefone
      t.bigint :estagiario_id
      t.bigint :professor_id
      t.datetime :inicio
      t.datetime :fim
      t.string :sala
      t.string :motivo_codigo
      t.text :motivo_detalhe
      t.string :last_event_id
      t.datetime :last_occurred_at
      t.timestamps
    end

    add_index :consulta_projections, :consulta_id, unique: true
    add_index :consulta_projections, :last_event_id, unique: true
    add_index :consulta_projections, :status

    create_table :read_model_events do |t|
      t.string :event_id, null: false
      t.string :event_type, null: false
      t.timestamps
    end

    add_index :read_model_events, :event_id, unique: true
  end
end
