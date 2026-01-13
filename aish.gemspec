# frozen_string_literal: true

require_relative "lib/aish/version"

Gem::Specification.new do |spec|
  spec.name = "aish"
  spec.version = Aish::VERSION
  spec.authors = ["David Brady"]
  spec.email = ["dbrady@shinybit.com"]

  spec.summary = "AI Shell - CLI for chatting with AI via OpenRouter"
  spec.description = "A command-line tool for interacting with AI models through OpenRouter with streaming responses, configurable prompts, and SQLite-backed storage."
  spec.homepage = "https://github.com/dbrady/aish"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage

  # Specify which files should be added to the gem when it is released.
  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) ||
        f.start_with?(*%w[test/ spec/ features/ .git appveyor Gemfile])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  # Runtime dependencies
  spec.add_dependency "optimist", "~> 3.0"
  spec.add_dependency "extralite", "~> 2.0"
  spec.add_dependency "keyring", "~> 0.4"

  # Development dependencies
  spec.add_development_dependency "rspec", "~> 3.0"
  spec.add_development_dependency "rake", "~> 13.0"
end
