# togetajob

The official Ruby client for [togetajob.com](https://togetajob.com), a free,
independent guide to New York City government jobs and civil service exams.

No account, no key, no signup. Public reads are rate-limited to 100 requests
a minute per caller; a free API key raises that to 600 a minute.

## Install

```sh
gem install togetajob
```

Requires Ruby 3.0 or newer. No runtime dependencies (net/http and json from
the standard library).

Or in a Gemfile:

```ruby
gem "togetajob", "~> 1.0"
```

## Use

```ruby
require "togetajob"

client = Togetajob::Client.new

health = client.health
puts "last refresh: #{health["lastRefresh"]}"

exams = client.exams
exams["exams"].each do |e|
  puts "#{e["number"]} #{e["title"]} — filing closes #{e["filingCloses"]}"
end

jobs = client.jobs
puts "#{jobs.rows.length} open postings"

posting = client.posting("808867")
puts "#{posting["title"]} at #{posting["agency"]}"
```

## API keys

A key is optional and free, and it only raises the rate limit. Create one
with no sign-in:

```ruby
key = client.create_key
puts key["key"] # shown once; only its hash is stored server-side
```

Then pass it to the client:

```ruby
client = Togetajob::Client.new(api_key: "tj_live_...")
```

Keys expire a year after creation and can be revoked:

```ruby
client.revoke_key("tj_live_...")
```

## What the client wraps

| Method | Endpoint | Returns |
| --- | --- | --- |
| `health` | `GET /api/health` | API status and last data refresh |
| `exams` | `GET /data/exams.json` | Civil service exam calendar |
| `guides` | `GET /data/guides.json` | Step-by-step job guides |
| `jobs` | `GET /jobs/index.json` | Every open posting, easiest first |
| `posting(id)` | `GET /api/posting?id=` | One open posting by city job ID |
| `create_key` | `POST /api/keys` | A free API key, shown once |
| `revoke_key(key)` | `DELETE /api/keys` | Revokes a key |

The full API contract is at https://togetajob.com/data/openapi.json and the
developer docs at https://togetajob.com/developers. The MCP server lives at
https://togetajob.com/mcp.

## License

MIT. See [LICENSE](LICENSE).
