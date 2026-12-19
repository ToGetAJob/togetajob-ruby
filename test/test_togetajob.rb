# frozen_string_literal: true

require "minitest/autorun"
require "webrick"
require "json"
require_relative "../lib/togetajob"

class TestTogetajob < Minitest::Test
  # A tiny local server that answers canned JSON, so tests run offline.
  # WEBrick's mount_proc does not support DELETE, so this uses a servlet
  # with explicit handlers for the methods the client uses.
  class StubServlet < WEBrick::HTTPServlet::AbstractServlet
    def initialize(server, router)
      super(server)
      @router = router
    end

    def do_GET(req, res) = serve(req, res)
    def do_POST(req, res) = serve(req, res)
    def do_DELETE(req, res) = serve(req, res)

    def serve(req, res)
      res["Content-Type"] = "application/json"
      body, status = @router.call(req)
      res.status = status
      res.body = body
    end
  end

  def setup
    @server = WEBrick::HTTPServer.new(
      Port: 0, Logger: WEBrick::Log.new(File::NULL), AccessLog: []
    )
    @server.mount("/", StubServlet, method(:route))
    @thread = Thread.new { @server.start }
    sleep 0.05 until @server.status == :Running
    @client = Togetajob::Client.new(base_url: "http://127.0.0.1:#{@server.config[:Port]}")
  end

  def teardown
    @server.shutdown
    @thread.join
  end

  def route(req)
    case [req.request_method, req.path]
    when ["GET", "/api/health"]
      ['{"ok":true,"lastRefresh":"2026-11-16"}', 200]
    when ["GET", "/data/exams.json"]
      ['{"about":"x","license":"CC-BY","checked":"2026-11-16","source":"DCAS","exams":[{"number":"7131","title":"Emergency Medical Specialist - EMT","titleCode":null,"filingOpens":"2026-10-07","filingCloses":"2026-11-18","closeStatus":"confirmed"}]}', 200]
    when ["GET", "/data/guides.json"]
      ['{"about":"x","license":"CC-BY","guides":[{"id":"nyc-911-operator","title":"911 Operator","officialTitle":"Police Communications Technician","agency":"NYPD Communications Section","summary":"Answer 911 calls.","startingPay":"$51,790/yr","startingPayAnnual":51790,"examRequired":true,"steps":[]}]}', 200]
    when ["GET", "/jobs/index.json"]
      ['{"asOf":"2026-11-16","categories":["Office"],"rows":[["chief-financial-officer-808149","Chief Financial Officer","Department of Environmental Protection","$250,000 to $282,253 a year",191526.4,"other",[5,10,13],["office-admin","technology"],"Queens",1,0,"95202","2026-12-27","2026-10-28",1,"808149",1,"dep tech data fin"]],"guides":[]}', 200]
    when ["GET", "/api/posting"]
      if req.query["id"] == "808867"
        ['{"found":true,"jobId":"808867","slug":"space-planner-technology-specialist-808867","title":"Space Planner Technology Specialist","civilTitle":"IT Project Specialist","agency":"Dept of Citywide Admin Svcs","titleCode":"06797","lastSeen":"2026-11-16","stillListed":true,"trackedSince":"2026-09-23","timesPosted":8,"openNow":6,"officialUrl":"https://cityjobs.nyc.gov/job/808867"}', 200]
      else
        ['{"found":false,"jobId":"000000"}', 200]
      end
    when ["POST", "/api/keys"]
      ['{"key":"tj_live_abc","limit":600,"window_seconds":60,"expires_at":"2027-11-16T00:00:00Z","note":"Keep this key secret."}', 201]
    when ["DELETE", "/api/keys"]
      if req["X-Api-Key"] == "tj_live_abc"
        ['{"revoked":true}', 200]
      else
        ['{"error":"Unknown key","code":"unknown_key"}', 404]
      end
    when ["GET", "/api/rate-limited"]
      ['{"error":"Rate limit exceeded","code":"rate_limited","resolution":"Wait a minute, or create a free key."}', 429]
    else
      ['{"error":"Not found","code":"not_found"}', 404]
    end
  end

  def test_health
    h = @client.health
    assert_equal true, h["ok"]
    assert_equal "2026-11-16", h["lastRefresh"]
  end

  def test_exams
    f = @client.exams
    assert_equal 1, f["exams"].length
    assert_equal "7131", f["exams"][0]["number"]
    assert_nil f["exams"][0]["titleCode"]
  end

  def test_guides
    f = @client.guides
    assert_equal "nyc-911-operator", f["guides"][0]["id"]
    assert_equal true, f["guides"][0]["examRequired"]
  end

  def test_jobs_decodes_positional_rows
    f = @client.jobs
    assert_equal 1, f.rows.length
    j = f.rows[0]
    assert_equal "chief-financial-officer-808149", j.slug
    assert_equal "Chief Financial Officer", j.title
    assert_equal "Department of Environmental Protection", j.agency
    assert_in_delta 191526.4, j.pay_sort_key
    assert_equal "other", j.tier
    assert_equal "Queens", j.borough_label
    assert_equal true, j.full_time
    assert_equal false, j.exam_required
    assert_equal "808149", j.job_id
    assert_equal "annual", j.pay_frequency
    assert_equal "2026-12-27", j.closes_at
    assert_equal 1, j.positions
  end

  def test_posting
    p = @client.posting("808867")
    assert_equal "Space Planner Technology Specialist", p["title"]
    assert_equal true, p["stillListed"]
  end

  def test_posting_not_found
    err = assert_raises(Togetajob::NotFoundError) { @client.posting("000000") }
    assert_equal 404, err.status
  end

  def test_create_and_revoke_key
    k = @client.create_key
    assert_equal "tj_live_abc", k["key"]
    assert_equal 600, k["limit"]
    assert_equal "2027-11-16T00:00:00Z", k["expires_at"]
    assert_equal({ "revoked" => true }, @client.revoke_key("tj_live_abc"))
  end

  def test_revoke_unknown_key_is_404
    err = assert_raises(Togetajob::APIError) { @client.revoke_key("tj_live_nope") }
    assert_equal 404, err.status
    assert_equal "unknown_key", err.code
  end

  def test_api_key_sent_as_header
    keyed = Togetajob::Client.new(base_url: "http://127.0.0.1:#{@server.config[:Port]}", api_key: "tj_live_abc")
    assert_equal({ "revoked" => true }, keyed.revoke_key("tj_live_abc"))
  end

  def test_api_error_carries_code_and_resolution
    err = assert_raises(Togetajob::APIError) { @client.send(:get, "/api/rate-limited") }
    assert_equal 429, err.status
    assert_equal "rate_limited", err.code
    assert_match(/Wait a minute/, err.message)
  end

  # Live smoke test against the real site. Skipped by default; run with
  # LIVE=1 so `rake test` stays offline and fast.
  def test_live_health
    skip "set LIVE=1 to hit the real site" unless ENV["LIVE"]
    h = Togetajob::Client.new.health
    assert_equal true, h["ok"]
  end
end
