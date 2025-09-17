module WheresBug
  class Routes
    def self.list
      require File.expand_path('config/environment.rb')
      Rails.application.routes.routes.map do |r|
        { verb: r.verb, path: r.path.spec.to_s, controller: r.defaults[:controller], action: r.defaults[:action] }
      end.each do |route|
        puts "#{route[:verb]} #{route[:path]} => #{route[:controller]}##{route[:action]}"
      end
    end
  end
end
