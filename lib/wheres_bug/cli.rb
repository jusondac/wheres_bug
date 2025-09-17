require 'thor'
require 'wheres_bug/routes'
require 'wheres_bug/seeker'

module WheresBug
  class CLI < Thor
    desc 'routes', 'List all routes in the Rails application'
    def routes
      WheresBug::Routes.list
    end

    desc 'seek', 'start interactive bug seeker'
    def seek
      WheresBug::Seeker.start
    end
  end
end
