class ConsultaProjectionPolicy < ApplicationPolicy
  def show? = usuario.present?
end
