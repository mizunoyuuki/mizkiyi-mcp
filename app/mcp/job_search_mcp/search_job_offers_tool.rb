module JobSearchMcp
  class SearchJobOffersTool < MCP::Tool
    DEFAULT_LIMIT = 10
    MAX_LIMIT = 50

    tool_name "search_job_offers"
    title "求人を検索"
    description <<~TEXT
      求人を検索して新着順に返します。条件はすべて省略でき、指定したものだけで絞り込みます。
      結果の description は先頭部分だけです。全文は get_job_offer に id を渡して取得してください。
      件数が多すぎるときは条件を足し、0 件のときは条件を減らすか言い換えて検索し直してください。
    TEXT
    input_schema(
      properties: {
        keyword: {
          type: "string",
          description: "職種・スキル・会社名・仕事内容・待遇などへの部分一致。空白区切りで AND 検索（例: 「Ruby 未経験」「看護師 夜勤なし」）"
        },
        location: {
          type: "string",
          description: "勤務地。都道府県・市区町村の部分一致（例: 「東京」「札幌市」）か、地方名（関東・首都圏・関西・東海・九州など）。リモートの求人は「リモート」"
        },
        employment_type: {
          type: "string",
          enum: JobOffer::EMPLOYMENT_TYPE_LABELS.keys,
          description: "雇用形態。full_time=正社員、contract=契約社員、part_time=アルバイト・パート、freelance=業務委託"
        },
        min_annual_salary: {
          type: "integer",
          minimum: 0,
          description: "希望年収の下限（円）。例: 5000000 = 500万円。給与の上限がこの額以上の求人に絞る。月額の求人は12倍して比べ、時給の求人は対象外"
        },
        limit: {
          type: "integer",
          minimum: 1,
          maximum: MAX_LIMIT,
          default: DEFAULT_LIMIT,
          description: "返す件数（既定 #{DEFAULT_LIMIT}、最大 #{MAX_LIMIT}）"
        },
        offset: {
          type: "integer",
          minimum: 0,
          default: 0,
          description: "先頭から読み飛ばす件数。続きを見るときに使う"
        }
      },
      additionalProperties: false
    )
    annotations(READ_ONLY_ANNOTATIONS)

    def self.call(keyword: nil, location: nil, employment_type: nil, min_annual_salary: nil, limit: DEFAULT_LIMIT, offset: 0)
      job_offers = JobOffer.search(keyword: keyword, location: location, employment_type: employment_type, min_annual_salary: min_annual_salary)
      page = job_offers.limit(limit.clamp(1, MAX_LIMIT)).offset([ offset, 0 ].max)

      JobSearchMcp.json_response(
        total_count: job_offers.count,
        offset: offset,
        job_offers: page.map { |job_offer| JobSearchMcp.job_offer_json(job_offer) }
      )
    end
  end
end
