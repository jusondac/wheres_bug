# frozen_string_literal: true

require_relative "wheres_bug/version"
require_relative "wheres_bug/cli"
require_relative "wheres_bug/routes" 
require_relative "wheres_bug/seeker"

module WheresBug
  class Error < StandardError; end
  
  # Main entry point for the gem
  def self.start
    CLI.start(ARGV)
  end
end
