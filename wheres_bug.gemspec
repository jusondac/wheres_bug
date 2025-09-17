# frozen_string_literal: true

require_relative "lib/wheres_bug/version"

Gem::Specification.new do |spec|
  spec.name = "wheres_bug"
  spec.version = WheresBug::VERSION
  spec.authors = ["Rejka Permana"]
  spec.email = ["rejkamuhammad@gmail.com"]

  spec.summary = "A Ruby gem to help you quickly locate and debug issues in your code."
  spec.description = "WheresBug is a developer tool that provides utilities for identifying, tracking, and resolving bugs in Ruby projects. It streamlines the debugging process and integrates easily into your workflow."
  spec.homepage = "https://github.com/rejka/wheres_bug"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 2.6.0"

  # spec.metadata["allowed_push_host"] = "TODO: Set to your gem server 'https://example.com'"

  # spec.metadata["homepage_uri"] = spec.homepage
  # spec.metadata["source_code_uri"] = "TODO: Put your gem's public repo URL here."
  # spec.metadata["changelog_uri"] = "TODO: Put your gem's CHANGELOG.md URL here."

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      (f == __FILE__) || f.match(%r{\A(?:(?:bin|test|spec|features)/|\.(?:git|circleci)|appveyor)})
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  # Core dependencies
  spec.add_dependency "thor", "~> 1.2"        # for CLI
  spec.add_dependency "tty-prompt", "~> 0.23" # for arrow key selection
  spec.add_dependency "rails", ">= 6.0"       # to hook into routes, environment

  # Development/test dependencies
  spec.add_development_dependency "rspec", "~> 3.12"
  spec.add_development_dependency "rubocop", "~> 1.60"

  # Uncomment to register a new dependency of your gem
  # spec.add_dependency "example-gem", "~> 1.0"

  # For more information and examples about making a new gem, check out our
  # guide at: https://bundler.io/guides/creating_gem.html
end
