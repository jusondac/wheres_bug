# lib/wheres_bug/seeker.rb
require 'tty-prompt'

module WheresBug
  class Seeker
    def self.start
      # load Rails app
      app_path = File.expand_path('./config/environment', Dir.pwd)
      require app_path

      prompt = TTY::Prompt.new

      routes = Rails.application.routes.routes.map do |r|
        path   = r.path.spec.to_s
        verb   = r.verb.inspect.gsub(%r{^/\^\\\b|\$\\\b/$}, '')
        "#{verb} #{path}"
      end.uniq

      if routes.empty?
        puts 'No routes found.'
        return
      end

      choice = prompt.select('Which route do you want to trace?', routes)

      verb, path = choice.split(' ', 2)

      trace = TracePoint.new(:call) do |tp|
        puts "➡️ Hit #{tp.defined_class}##{tp.method_id}" if tp.defined_class.to_s.end_with?('Controller')
      end

      trace.enable

      env = Rack::MockRequest.env_for(path, method: verb)
      status, headers, body = Rails.application.call(env)

      puts "Response: #{status}"
      body.each { |chunk| puts chunk }

      trace.disable
    end
  end
end
