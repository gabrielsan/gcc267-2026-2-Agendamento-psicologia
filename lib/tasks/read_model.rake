namespace :read_model do
  desc "Consume eventos that update the consulta read model"
  task consume: :environment do
    ReadModels::Consumer.new.run
  end
end
