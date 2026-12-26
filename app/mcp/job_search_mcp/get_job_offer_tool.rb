module JobSearchMcp
  class GetJobOfferTool < MCP::Tool
    tool_name "get_job_offer"
    title "求人の詳細を取得"
    description "求人 ID を指定して、仕事内容の全文を含む詳細を返します。ID は search_job_offers の結果に含まれます。"
    input_schema(
      properties: {
        id: { type: "integer", minimum: 1, description: "求人 ID" }
      },
      required: [ "id" ],
      additionalProperties: false
    )
    annotations(READ_ONLY_ANNOTATIONS)

    def self.call(id:)
      job_offer = JobOffer.find_by(id: id)
      return JobSearchMcp.error_response("求人 ID #{id} は見つかりませんでした。") unless job_offer

      JobSearchMcp.json_response(JobSearchMcp.job_offer_json(job_offer, full_description: true))
    end
  end
end
