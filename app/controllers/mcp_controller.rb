# MCP（Streamable HTTP）の入口。GET・POST・DELETE /mcp をすべて SDK に渡す。
#
# リクエストごとにサーバーを作るステートレス構成（MCP Ruby SDK の Rails 向けの書き方）。
# セッションを持たないので Puma のワーカーやスレッドが複数でも動き、開発中のコード再読み込みにも追従する。
class McpController < ActionController::API
  def handle
    transport = MCP::Server::Transports::StreamableHTTPTransport.new(
      JobSearchMcp.build_server,
      stateless: true,
      # レスポンスは 1 回で返し切るので、開きっぱなしの通知ストリームは提供しない
      serve_subscriptions_listen: false,
      # DNS リバインディング対策で、Host は localhost のほかに MCP_ALLOWED_HOSTS（カンマ区切り）だけ受け付ける
      allowed_hosts: ENV.fetch("MCP_ALLOWED_HOSTS", "").split(",").map(&:strip).compact_blank
    )
    status, headers, body = transport.handle_request(request)

    # SDK が組み立てた Rack レスポンスをそのまま返す（JSON・SSE・202 などの使い分けは SDK に任せる）
    response.status = status
    response.headers.merge!(headers)
    self.response_body = body
  end
end
