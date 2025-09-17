# lib/wheres_bug/seeker.rb
require 'tty-prompt'

module WheresBug
  class Seeker
    def self.start
      new.interactive_debug
    end

    def initialize
      # Load Rails app
      app_path = File.expand_path('./config/environment', Dir.pwd)
      require app_path

      @prompt = TTY::Prompt.new
      @call_stack = []
      @step_mode = true
      @current_depth = 0
    end

    def interactive_debug
      route_info = select_route
      return unless route_info

      puts "\n🔍 Starting interactive debugging for: #{route_info[:display]}"
      puts "📍 Controller: #{route_info[:controller]}##{route_info[:action]}"
      puts "━" * 60

      setup_tracing
      execute_request(route_info)
      cleanup_tracing

      puts "\n✅ Debugging session completed!"
    end

    private

    def select_route
      routes = Rails.application.routes.routes.map do |r|
        path = r.path.spec.to_s.gsub(/\(\.\w+\)/, '') # Clean up format extensions
        verb = r.verb.to_s
        controller = r.defaults[:controller]
        action = r.defaults[:action]
        
        next if controller.nil? || action.nil?
        
        {
          display: "#{verb.ljust(6)} #{path.ljust(30)} → #{controller}##{action}",
          verb: verb,
          path: path,
          controller: controller,
          action: action
        }
      end.compact.uniq { |r| r[:display] }

      if routes.empty?
        puts '❌ No routes found.'
        return nil
      end

      choice = @prompt.select('🛣️  Which route do you want to trace?', routes.map { |r| r[:display] })
      routes.find { |r| r[:display] == choice }
    end

    def setup_tracing
      @trace = TracePoint.new(:call, :return) do |tp|
        handle_trace_event(tp)
      end
      @trace.enable
    end

    def cleanup_tracing
      @trace.disable if @trace
    end

    def execute_request(route_info)
      begin
        env = Rack::MockRequest.env_for(route_info[:path], method: route_info[:verb])
        status, _headers, _body = Rails.application.call(env)
        
        puts "\n📊 Response Status: #{status}"
        if status == 200
          puts "✅ Request completed successfully"
        else
          puts "⚠️  Request completed with status: #{status}"
        end
      rescue => e
        puts "\n❌ Error during request execution: #{e.message}"
        puts "🔍 This might be where your bug is!"
      end
    end

    def handle_trace_event(tp)
      case tp.event
      when :call
        handle_method_call(tp)
      when :return
        handle_method_return(tp)
      end
    end

    def handle_method_call(tp)
      return unless should_trace_method?(tp)

      method_info = {
        class: tp.defined_class,
        method: tp.method_id,
        file: tp.path,
        line: tp.lineno,
        depth: @current_depth
      }

      @call_stack.push(method_info)
      @current_depth += 1

      display_method_entry(method_info)
      
      if should_step_into?(method_info)
        pause_for_user_interaction(method_info)
      end
    end

    def handle_method_return(tp)
      return unless should_trace_method?(tp)
      
      if @call_stack.any? && @call_stack.last[:method] == tp.method_id
        method_info = @call_stack.pop
        @current_depth -= 1
        display_method_exit(method_info, tp)
      end
    end

    def should_trace_method?(tp)
      class_name = tp.defined_class.to_s
      method_name = tp.method_id.to_s
      
      # Include controllers, services, models, and other app classes
      return false if class_name.start_with?('ActiveSupport', 'ActionController', 'ActionView')
      return false if class_name.include?('ActiveRecord') && !app_model?(class_name)
      return false if method_name.start_with?('_')
      return false if tp.path&.include?('/gems/')
      
      # Focus on application code
      tp.path&.include?(Rails.root.to_s) || class_name.end_with?('Controller', 'Service', 'Worker')
    end

    def app_model?(class_name)
      # Check if it's an application model (not internal ActiveRecord)
      class_name.constantize.ancestors.include?(ApplicationRecord) rescue false
    end

    def should_step_into?(method_info)
      return false unless @step_mode
      
      class_name = method_info[:class].to_s
      method_name = method_info[:method].to_s
      
      # Always step into controllers
      return true if class_name.end_with?('Controller')
      
      # Step into services, workers, and other interesting classes
      return true if class_name.end_with?('Service', 'Worker', 'Job')
      
      # Step into models if they have business logic
      return true if app_model?(class_name) && !%w[initialize save save! update update! destroy].include?(method_name)
      
      false
    end

    def display_method_entry(method_info)
      indent = "  " * method_info[:depth]
      class_name = method_info[:class].to_s
      method_name = method_info[:method].to_s
      
      icon = get_method_icon(class_name)
      puts "#{indent}#{icon} #{class_name}##{method_name}"
      puts "#{indent}   📂 #{method_info[:file]}:#{method_info[:line]}"
    end

    def display_method_exit(method_info, _tp)
      return unless @current_depth < 2 # Only show exit for top-level methods
      
      indent = "  " * method_info[:depth]
      puts "#{indent}⬅️  Exiting #{method_info[:class]}##{method_info[:method]}"
    end

    def get_method_icon(class_name)
      case class_name
      when /Controller$/
        "🎮"
      when /Service$/
        "⚙️"
      when /Worker$/, /Job$/
        "👷"
      when /Model$/, /Record$/
        "🗃️"
      else
        "📦"
      end
    end

    def pause_for_user_interaction(method_info)
      class_name = method_info[:class].to_s
      method_name = method_info[:method].to_s
      
      puts "\n" + "─" * 50
      puts "🔍 Now entering: #{class_name}##{method_name}"
      
      choices = [
        { name: "Continue stepping through this method", value: :continue },
        { name: "Skip to end of current method", value: :skip },
        { name: "Stop tracing and finish request", value: :finish }
      ]
      
      # Add option to dive deeper if we're calling other methods
      if method_might_call_others?(method_info)
        choices.insert(1, { name: "Dive deeper into called methods", value: :dive })
      end
      
      choice = @prompt.select("What would you like to do?", choices)
      
      case choice
      when :continue
        # Keep stepping
        puts "⏩ Continuing step-by-step..."
      when :dive
        puts "🔍 Will trace deeper method calls..."
        # Continue with current settings
      when :skip
        puts "⏭️  Skipping to end of #{method_name}..."
        temporarily_disable_stepping_for_method(method_info)
      when :finish
        puts "🏁 Finishing request without further tracing..."
        @step_mode = false
      end
      
      puts "─" * 50 + "\n"
    end

    def method_might_call_others?(method_info)
      # Heuristic: controllers and services likely call other methods
      class_name = method_info[:class].to_s
      class_name.end_with?('Controller', 'Service', 'Worker')
    end

    def temporarily_disable_stepping_for_method(_method_info)
      # This is a simplified approach - in a more complex implementation,
      # you'd track the call stack depth and re-enable when exiting this method
      original_step_mode = @step_mode
      @step_mode = false
      
      # Re-enable when we exit this method (simplified)
      Thread.new do
        sleep 0.1 # Give it a moment
        @step_mode = original_step_mode
      end
    end
  end
end
