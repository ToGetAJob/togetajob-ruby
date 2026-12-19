# frozen_string_literal: true

module Togetajob
  # Job is one open city job posting, decoded from the compact positional rows
  # of /jobs/index.json (see fromIndexRow in the site's src/lib/jobrow.js).
  #
  # Row positions: 0 slug, 1 title, 2 agency, 3 salary_text, 4 pay_sort_key,
  # 5 tier, 6 category_indexes, 7 tags, 8 borough_label, 9 full_time (1/0),
  # 10 exam_required (1/0/nil), 11 title_code, 12 closes_at, 13 posted_at,
  # 14 positions, 15 job_id, 16 pay_frequency (1=annual), 17 keywords.
  class Job
    attr_reader :slug, :title, :agency, :salary_text, :pay_sort_key, :tier,
                :category_indexes, :tags, :borough_label, :full_time,
                :exam_required, :title_code, :closes_at, :posted_at,
                :positions, :job_id, :pay_frequency, :keywords

    def self.from_row(row)
      new(
        slug: row[0],
        title: row[1],
        agency: row[2],
        salary_text: row[3],
        pay_sort_key: row[4],
        tier: row[5],
        category_indexes: row[6],
        tags: row[7],
        borough_label: row[8],
        full_time: row[9] != 0,
        exam_required: row[10].nil? ? nil : row[10] == 1,
        title_code: row[11],
        closes_at: row[12],
        posted_at: row[13],
        positions: row[14],
        job_id: row[15] || "",
        pay_frequency: row[16] == 1 ? "annual" : nil,
        keywords: row[17] || ""
      )
    end

    def initialize(**attrs)
      attrs.each { |k, v| instance_variable_set(:"@#{k}", v) }
    end
  end

  # JobsIndex is the /jobs/index.json feed: every open posting, sorted easiest
  # to get first, plus the category list, the guide summaries, and the date
  # the data was checked.
  class JobsIndex
    attr_reader :as_of, :categories, :rows, :guides

    def self.from_json(body)
      new(
        as_of: body["asOf"],
        categories: body["categories"],
        rows: (body["rows"] || []).map { |r| Job.from_row(r) },
        guides: body["guides"] || []
      )
    end

    def initialize(as_of:, categories:, rows:, guides:)
      @as_of = as_of
      @categories = categories
      @rows = rows
      @guides = guides
    end
  end
end
