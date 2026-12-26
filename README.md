# mizkiyi-mcp

PostgreSQL だけで動く求人検索と、それを MCP クライアント（Claude Code など）から使うための MCP サーバー。

## セットアップ

devcontainer の中で動かす前提です。

```sh
dc up            # コンテナを起動（初回は bin/setup で gem のインストールと DB の作成まで行う）
dc bin/rails db:seed   # サンプル求人を作り直す（開発環境のみ・約 6,900 件・すべて架空のデータ）
```

## 求人検索

`JobOffer.search` で、次の条件を組み合わせて検索できます（すべて省略可、新着順）。

| 条件 | 内容 |
| --- | --- |
| `keyword` | タイトル・会社名・勤務地・仕事内容への部分一致。空白区切りで AND 検索 |
| `location` | 勤務地の部分一致（「東京」「札幌市」）。「関西」「首都圏」などの地方名は都道府県に展開して絞り込む |
| `employment_type` | `full_time`（正社員）/ `contract`（契約社員）/ `part_time`（アルバイト・パート）/ `freelance`（業務委託） |
| `min_annual_salary` | 希望年収（円）。給与の上限がこの額以上の求人に絞る。月額は 12 倍で比較、時給の求人は対象外 |

キーワード検索は、タイトル・会社名・勤務地・仕事内容をつないだ生成列 `search_text` に対する `ILIKE '%…%'` で、
`pg_trgm` の GIN 索引が効きます（3 文字未満のキーワードは索引を使えないため全件を走査します）。

## MCP サーバー

ツールは 2 つです。

- `search_job_offers` … 上の条件で検索（`limit` / `offset` で件数と続きを指定）
- `get_job_offer` … 求人 ID を指定して、仕事内容の全文を含む詳細を取得

### stdio で使う（Claude Code など）

`bin/mcp` が stdio の MCP サーバーです。ホストの Claude Code から使うときは、このリポジトリで次を実行します。

```sh
claude mcp add mizkiyi-job-search -- dc bin/mcp
```

`dc` を使わない場合は、起動中のコンテナで直接実行します。

```sh
claude mcp add mizkiyi-job-search -- docker exec -i -u vscode -w /workspaces/mizkiyi-mcp \
  mizkiyi_mcp-rails-app-1 /home/vscode/.local/bin/mise exec -- bin/mcp
```

### HTTP で使う（Streamable HTTP）

Rails サーバーの起動中は `POST /mcp` でも使えます（`GET` / `DELETE /mcp` も仕様どおりに応答します）。
リクエストごとにサーバーを作るステートレス構成で、セッションは持ちません。

```sh
curl -X POST http://localhost:3000/mcp \
  -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"search_job_offers","arguments":{"keyword":"Ruby 未経験","location":"関西"}}}'
```

- DNS リバインディング対策のため、`Host` は `localhost` / `127.0.0.1` / `::1` のみ受け付けます。
- 認証はありません。外部に公開するときは、認証（SDK の `token_verifier` など）と `allowed_hosts` の設定を足してください。
- `compose.yaml` では 3000 番ポートを公開していないので、ホストから HTTP で使うにはポートの公開が必要です。

## デプロイ（Lightsail + Kamal）

Lightsail のインスタンス 1 台（Ubuntu 24.04・メモリ 1GB）に、Kamal でアプリ・kamal-proxy・PostgreSQL を載せます。

- サーバーと DNS（Route 53 の A レコード）は `terraform/` で作ります（AWS プロファイル `mizuno`、東京リージョン）。
- `https://mcp.mizkiyi.com` で公開します。証明書は kamal-proxy が Let's Encrypt から自動で取ります。
- イメージは Docker Hub などを使わず、手元に立てたレジストリ（`localhost:5555`）から SSH 経由でサーバーへ渡します。
- Kamal はホスト（Mac）で実行します（devcontainer の中からは、手元のレジストリに届かないため使えません）。

### 初回

```sh
# 1. SSH 鍵を作る（Lightsail に登録できるのは RSA 鍵）
ssh-keygen -t rsa -b 4096 -N "" -C mizkiyi-mcp-lightsail -f ~/.ssh/mizkiyi_mcp_lightsail

# 2. サーバーと DNS を作る（終わったら dig +short mcp.mizkiyi.com でサーバーの IP が返ることを確認）
terraform -chdir=terraform init
terraform -chdir=terraform apply

# 3. Kamal の秘密情報を用意する（.kamal/database_password はコミットしない）
mkdir -p .kamal
openssl rand -hex 24 > .kamal/database_password
cat > .kamal/secrets <<'EOF'
RAILS_MASTER_KEY=$(cat config/master.key)
MIZKIYI_MCP_DATABASE_PASSWORD=$(cat .kamal/database_password)
POSTGRES_PASSWORD=$MIZKIYI_MCP_DATABASE_PASSWORD
EOF

# 4. デプロイする（初回はサーバーへの Docker のインストールから行う）
gem install kamal -v 2.13.0
kamal setup

# 5. サンプル求人を入れる（既存の求人はすべて消える）
kamal seed-sample
```

`config/deploy.yml` はサーバーの IP を `terraform output` から読むので、IP を書き写す必要はありません。

### 2 回目以降

```sh
kamal deploy
```

### 動作確認

```sh
curl https://mcp.mizkiyi.com/up
claude mcp add --transport http mizkiyi-job-search-prod https://mcp.mizkiyi.com/mcp
```

ChatGPT や Claude（Web・デスクトップ・スマホ）には、カスタムコネクタとして `https://mcp.mizkiyi.com/mcp` を登録します（認証なし）。

### 片付け

```sh
terraform -chdir=terraform destroy
```
