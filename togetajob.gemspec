# frozen_string_literal: true

require_relative "lib/togetajob/version"

Gem::Specification.new do |spec|
  spec.name = "togetajob"
  spec.version = Togetajob::VERSION
  spec.authors = ["togetajob"]
  spec.email = ["auth@togetajob.com"]
  spec.summary = "Official Ruby client for togetajob.com, the free guide to NYC government jobs"
  spec.description = "Read the togetajob.com public API and open data feeds: the civil service " \
                     "exam calendar, step-by-step job guides, and every open New York City " \
                     "government job posting. No account, no key, no signup; a free API key " \
                     "raises the rate limit from 100 to 600 requests a minute."
  spec.homepage = "https://togetajob.com"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/ToGetAJob/togetajob-ruby"
  spec.metadata["documentation_uri"] = "https://togetajob.com/developers"
  spec.metadata["bug_tracker_uri"] = "https://github.com/ToGetAJob/togetajob-ruby/issues"

  spec.files = Dir["lib/**/*", "README.md", "LICENSE"]
  spec.require_paths = ["lib"]

  # No runtime dependencies: net/http and json from the standard library.
  spec.add_development_dependency "minitest", "~> 5.0"
  spec.add_development_dependency "rake", "~> 13.0"
end
