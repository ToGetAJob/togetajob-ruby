# frozen_string_literal: true

require "json"
require "net/http"
require "uri"

module Togetajob
  # Client talks to the togetajob public API and data feeds.
  class Client
    # @param base_url [String] the site to talk to (default: the public site)
    # @param api_key [String, nil] an optional free API key, sent as X-Api-Key.
    #   Without one the client reads as an anonymous caller (100 requests a
    #   minute); with one the limit is 600 a minute. Create one with #create_key.
    def initialize(base_url: Togetajob::DEFAULT_BASE_URL, api_key: nil)
      @base_url = base_url.sub(%r{/+\z}, "")
      @api_key = api_key
    end

    # Health reports whether the API is up and the date of the last refresh.
    # @return [Hash] {"ok" => true, "lastRefresh" => "2026-11-16"}
    def health
      get("/api/health")
    end

    # Exams returns the civil service exam calendar: every exam with its
    # filing window, fee, and waivers.
    # @return [Hash] {"exams" => [Exam, ...], ...}
    def exams
      get("/data/exams.json")
    end

    # Guides returns the step-by-step job guides: what each entry-level city
    # title pays, whether it needs an exam, and the exact steps to get hired.
    # @return [Hash] {"guides" => [Guide, ...], ...}
    def guides
      get("/data/guides.json")
    end

    # Jobs returns the open-postings index: every open city job posting,
    # sorted easiest to get first.
    # @return [JobsIndex]
    def jobs
      JobsIndex.from_json(get("/jobs/index.json"))
    end

    # Posting looks up one open posting by its city job ID (the number in the
    # official posting URL, e.g. "808867").
    # @return [Hash] the posting
    # @raise [NotFoundError] when no open posting has that ID
    def posting(job_id)
      body = get("/api/posting?id=#{URI.encode_www_form_component(job_id.to_s)}")
      raise NotFoundError, "no open posting with id #{job_id}" unless body["found"]

      body
    end

    # CreateKey mints a free, anonymous API key (no sign-in). The key is
    # returned once, in full; only its hash is stored server-side, so keep it
    # somewhere safe. It raises the rate limit from 100 to 600 requests a
    # minute and expires a year after creation. At most 5 keys an hour can be
    # created from one caller.
    # @return [Hash] {"key" => "tj_live_...", "limit" => 600, ...}
    def create_key
      post("/api/keys")
    end

    # RevokeKey deletes the key. After revocation the caller falls back to
    # the anonymous 100-requests-a-minute limit. Revoking an unknown key
    # raises a 404 APIError.
    def revoke_key(key)
      delete("/api/keys", api_key: key)
    end

    private

    def get(path, api_key: @api_key)
      request(:get, path, api_key: api_key)
    end

    def post(path, api_key: @api_key)
      request(:post, path, api_key: api_key)
    end

    def delete(path, api_key: @api_key)
      request(:delete, path, api_key: api_key)
    end

    def request(method, path, api_key:)
      uri = URI(@base_url + path)
      req = case method
            when :get then Net::HTTP::Get.new(uri)
            when :post then Net::HTTP::Post.new(uri)
            when :delete then Net::HTTP::Delete.new(uri)
            end
      req["X-Api-Key"] = api_key if api_key && !api_key.empty?
      req["Content-Type"] = "application/json" if method == :post
      # Net::HTTP.start (not Net::HTTP.new + bare request): the bare form
      # drops chunked SSL responses mid-body on this site (EOFError), while
      # the start block reads them cleanly.
      resp = Net::HTTP.start(uri.host, uri.port,
                             use_ssl: uri.scheme == "https",
                             open_timeout: 10, read_timeout: 30) do |http|
        http.request(req)
      end
      body = resp.body.to_s
      unless resp.is_a?(Net::HTTPSuccess)
        parsed = begin
          JSON.parse(body)
        rescue JSON::ParserError
          {}
        end
        message = parsed["error"] || body.strip
        message = resp.message if message.empty?
        message += ": #{parsed['resolution']}" if parsed["resolution"]
        raise APIError.new(status: resp.code.to_i, code: parsed["code"], message: message)
      end
      JSON.parse(body)
    end
  end
end
