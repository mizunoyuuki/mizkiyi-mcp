# 求人検索の MCP サーバー。HTTP（McpController）と stdio（bin/mcp）の両方から使う。
module JobSearchMcp
  # 検索結果の description は先頭だけにして、LLM に渡す量を抑える（全文は get_job_offer で取る）
  DESCRIPTION_EXCERPT_LENGTH = 120

  READ_ONLY_ANNOTATIONS = {
    read_only_hint: true,
    destructive_hint: false,
    idempotent_hint: true,
    open_world_hint: false
  }.freeze

  def self.build_server
    MCP::Server.new(
      name: "mizkiyi-job-search",
      title: "求人検索",
      version: "1.0.0",
      instructions: <<~TEXT,
        求人データベースを検索できます。
        まず search_job_offers で候補を探し、仕事内容の全文が必要になったら get_job_offer に id を渡してください。
      TEXT
      tools: [ SearchJobOffersTool, GetJobOfferTool ]
    )
  end

  def self.job_offer_json(job_offer, full_description: false)
    {
      id: job_offer.id,
      title: job_offer.title,
      company_name: job_offer.company_name,
      location: job_offer.location,
      employment_type: job_offer.employment_type_label,
      salary: job_offer.salary_label,
      published_on: job_offer.published_at.to_date.iso8601,
      description: full_description ? job_offer.description : job_offer.description.truncate(DESCRIPTION_EXCERPT_LENGTH)
    }
  end

  def self.json_response(payload)
    MCP::Tool::Response.new([ { type: "text", text: JSON.pretty_generate(payload) } ])
  end

  def self.error_response(message)
    MCP::Tool::Response.new([ { type: "text", text: message } ], error: true)
  end
end
