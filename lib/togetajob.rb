# frozen_string_literal: true

require_relative "togetajob/version"
require_relative "togetajob/client"
require_relative "togetajob/types"

# Togetajob is the official Ruby client for togetajob.com, a free,
# independent guide to New York City government jobs and civil service exams.
#
# The public API needs no account and no key. Public reads are rate-limited
# to 100 requests a minute per caller; a free API key (created with
# Client#create_key, no sign-in) raises that to 600 a minute.
module Togetajob
  # The public togetajob site.
  DEFAULT_BASE_URL = "https://togetajob.com"

  class Error < StandardError; end

  # A non-2xx response from the API. The body is JSON
  # ({"error": "...", "code": "..."}) and both fields are carried here.
  class APIError < Error
    attr_reader :status, :code

    def initialize(status:, code:, message:)
      @status = status
      @code = code
      super(message)
    end
  end

  # A posting that does not exist (the API said found: false).
  class NotFoundError < APIError
    def initialize(message)
      super(status: 404, code: "not_found", message: message)
    end
  end
end
