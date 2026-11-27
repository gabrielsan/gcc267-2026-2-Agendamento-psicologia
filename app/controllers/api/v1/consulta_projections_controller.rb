module Api
  module V1
    class ConsultaProjectionsController < BaseController
      def show
        projection = ConsultaProjection.find(params[:id])
        render json: { consulta: projection.as_json(except: %i[id created_at updated_at]) }
      end
    end
  end
end
