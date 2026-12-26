# 開発用のサンプル求人を作り直す（会社名も含めてすべて架空のデータ）。
#
# どんな条件で検索しても何かしら当たるように、次の求人を作る（合計 約 6,900 件）。
#   - 全 47 都道府県 × 全職種の組み合わせに 2 件ずつ
#   - 都市部の上乗せ分と、リモート（全国）の求人
# 乱数の種を固定しているので、何度実行しても同じ内容になる（掲載日だけは実行時点が基準）。
# 既存の求人はすべて消してから入れ直す。
module SampleJobOffers
  RANDOM_SEED = 20261221

  CITIES = {
    "北海道" => %w[札幌市 旭川市 函館市],
    "青森県" => %w[青森市 八戸市],
    "岩手県" => %w[盛岡市 一関市],
    "宮城県" => %w[仙台市 石巻市],
    "秋田県" => %w[秋田市 横手市],
    "山形県" => %w[山形市 鶴岡市],
    "福島県" => %w[福島市 郡山市 いわき市],
    "茨城県" => %w[水戸市 つくば市],
    "栃木県" => %w[宇都宮市 小山市],
    "群馬県" => %w[前橋市 高崎市],
    "埼玉県" => %w[さいたま市 川口市 川越市],
    "千葉県" => %w[千葉市 船橋市 柏市],
    "東京都" => %w[千代田区 中央区 港区 新宿区 渋谷区 品川区 八王子市 立川市],
    "神奈川県" => %w[横浜市 川崎市 相模原市 藤沢市],
    "新潟県" => %w[新潟市 長岡市],
    "富山県" => %w[富山市 高岡市],
    "石川県" => %w[金沢市 小松市],
    "福井県" => %w[福井市 敦賀市],
    "山梨県" => %w[甲府市 富士吉田市],
    "長野県" => %w[長野市 松本市],
    "岐阜県" => %w[岐阜市 大垣市],
    "静岡県" => %w[静岡市 浜松市],
    "愛知県" => %w[名古屋市 豊田市 岡崎市],
    "三重県" => %w[津市 四日市市],
    "滋賀県" => %w[大津市 草津市],
    "京都府" => %w[京都市 宇治市],
    "大阪府" => %w[大阪市 堺市 東大阪市],
    "兵庫県" => %w[神戸市 姫路市 西宮市],
    "奈良県" => %w[奈良市 橿原市],
    "和歌山県" => %w[和歌山市 田辺市],
    "鳥取県" => %w[鳥取市 米子市],
    "島根県" => %w[松江市 出雲市],
    "岡山県" => %w[岡山市 倉敷市],
    "広島県" => %w[広島市 福山市],
    "山口県" => %w[山口市 下関市],
    "徳島県" => %w[徳島市 鳴門市],
    "香川県" => %w[高松市 丸亀市],
    "愛媛県" => %w[松山市 今治市],
    "高知県" => %w[高知市 南国市],
    "福岡県" => %w[福岡市 北九州市 久留米市],
    "佐賀県" => %w[佐賀市 唐津市],
    "長崎県" => %w[長崎市 佐世保市],
    "熊本県" => %w[熊本市 八代市],
    "大分県" => %w[大分市 別府市],
    "宮崎県" => %w[宮崎市 都城市],
    "鹿児島県" => %w[鹿児島市 霧島市],
    "沖縄県" => %w[那覇市 沖縄市]
  }.freeze

  OFFERS_PER_PREFECTURE_AND_OCCUPATION = 2

  # 都市部は求人を上乗せし、給与もやや高めにする
  EXTRA_OFFERS = {
    "東京都" => 200,
    "大阪府" => 80,
    "神奈川県" => 50,
    "愛知県" => 50,
    "福岡県" => 30,
    "北海道" => 30,
    "埼玉県" => 30,
    "千葉県" => 30,
    "兵庫県" => 30,
    "京都府" => 30
  }.freeze
  REMOTE_OFFERS = 120
  SALARY_FACTORS = { "東京都" => 1.1, "神奈川県" => 1.0, "大阪府" => 1.0, "愛知県" => 1.0 }.freeze
  DEFAULT_SALARY_FACTOR = 0.92
  REMOTE_SALARY_FACTOR = 1.0
  MINIMUM_HOURLY_WAGE = 1_100

  NAME_STEMS = %w[
    ハルカゼ ミナト コトノハ ソラマメ ツキミ イロハ カザミ ヒカリ タカミネ アオバ
    ユキノ ホシゾラ ミドリノ アサギリ カエデ シオサイ ハナミズキ ヤマビコ コハク ルリイロ
    ツバメ スズラン トキワ ナギサ ヒナタ フタバ モミジ イナホ サザナミ オボロ
  ].freeze
  COMPANIES_PER_INDUSTRY = 8

  # 業種ごとの会社名の型（%s に NAME_STEMS のどれかが入る）
  COMPANY_NAME_FORMATS = {
    it: [ "株式会社%sテクノロジーズ", "%sソフト株式会社", "株式会社%sシステムズ", "株式会社%sラボ" ],
    creative: [ "株式会社%sデザイン", "株式会社%sクリエイティブ", "%sスタジオ株式会社" ],
    business: [ "株式会社%s商事", "%sコーポレーション株式会社", "株式会社%sパートナーズ" ],
    consulting: [ "株式会社%sコンサルティング", "%sアドバイザリー株式会社" ],
    real_estate: [ "株式会社%s不動産", "%sホーム株式会社" ],
    finance: [ "%sライフプランニング株式会社", "株式会社%sファイナンス" ],
    medical: [ "医療法人%s会", "%sクリニック", "%s総合病院" ],
    pharmacy: [ "株式会社%s薬局", "%sファーマシー株式会社" ],
    welfare: [ "社会福祉法人%s会", "株式会社%sケア" ],
    childcare: [ "社会福祉法人%s福祉会", "株式会社%sキッズ" ],
    manufacturing: [ "株式会社%s製作所", "%s工業株式会社", "%s精機株式会社" ],
    construction: [ "株式会社%s建設", "%s電工株式会社", "株式会社%s工務店" ],
    logistics: [ "%s物流株式会社", "%s運輸株式会社" ],
    retail: [ "株式会社%sリテール", "%sストア株式会社" ],
    food: [ "株式会社%sフーズ", "%sダイニング株式会社" ],
    hospitality: [ "%sホテルズ株式会社", "株式会社%sリゾート" ],
    service: [ "株式会社%sサービス", "%sビルメンテナンス株式会社" ],
    education: [ "株式会社%sゼミナール", "%sアカデミー株式会社" ],
    agriculture: [ "株式会社%sファーム", "農業法人%s農園" ]
  }.freeze

  # 業種ならではの待遇。業務委託以外の求人には必ず 1〜2 個付ける
  INDUSTRY_PERKS = {
    it: %w[フレックスタイム制 書籍購入補助 最新PC支給],
    creative: %w[フレックスタイム制 最新PC支給],
    business: %w[インセンティブあり 資格手当あり],
    consulting: %w[成果賞与あり 海外案件あり],
    real_estate: %w[インセンティブあり 宅建手当あり],
    finance: %w[インセンティブあり 資格手当あり],
    medical: %w[夜勤なし 託児所あり 資格手当あり],
    pharmacy: %w[薬剤師手当あり 調剤未経験OK],
    welfare: %w[夜勤手当あり 資格手当あり 託児所あり],
    childcare: %w[持ち帰り仕事なし 借り上げ社宅あり],
    manufacturing: %w[寮完備 皆勤手当あり 残業代全額支給],
    construction: %w[資格手当あり 直行直帰OK],
    logistics: %w[皆勤手当あり 車通勤OK],
    retail: %w[社員割引あり 髪色自由],
    food: %w[まかないあり 社員割引あり],
    hospitality: %w[社員寮あり 英語を活かせる 社員割引あり],
    service: %w[皆勤手当あり 髪色自由],
    education: %w[研修制度あり 授業準備手当あり],
    agriculture: %w[寮完備 車通勤OK]
  }.freeze

  EMPLOYEE_FEATURES = %w[
    賞与年2回 交通費支給 社会保険完備 退職金制度あり 産休・育休取得実績あり 残業月20時間以内 転勤なし
    服装自由 車通勤OK 駅から徒歩5分 資格取得支援あり 研修制度あり 第二新卒歓迎 ブランクOK シニア歓迎
    U・Iターン歓迎 副業OK
  ].freeze
  PART_TIME_FEATURES = %w[
    週2日からOK 1日4時間からOK 扶養内OK 学生歓迎 主婦・主夫歓迎 WワークOK 日払いOK シフト自由
    交通費支給 服装自由 ブランクOK シニア歓迎
  ].freeze
  FREELANCE_FEATURES = %w[週3日から稼働OK 長期案件 稼働時間の相談可 即日稼働OK].freeze

  WORKING_HOURS = {
    office: [ "9:00〜18:00（休憩60分）", "9:30〜18:30（休憩60分）", "10:00〜19:00（休憩60分）", "フレックスタイム制（コアタイム11:00〜15:00）" ],
    shift: [ "シフト制（実働8時間）", "7:00〜16:00／13:00〜22:00のシフト制", "早番・遅番のシフト制（実働8時間）" ],
    part_time: [ "9:00〜15:00の間で1日4時間〜", "17:00〜22:00の間で1日3時間〜", "シフト制（1日4〜8時間）", "10:00〜16:00（休憩60分）" ],
    freelance: [ "週3〜5日（稼働時間は相談可）", "月140〜180時間" ]
  }.freeze
  HOLIDAYS = {
    office: [ "完全週休2日制（土日祝）、年間休日125日", "土日祝休み、夏季・年末年始休暇あり", "完全週休2日制（土日）、年間休日120日" ],
    shift: [ "シフト制（月8〜10日休み）", "週休2日制（シフト制）、有給休暇あり", "4週8休、年間休日110日" ],
    part_time: [ "シフト制（希望休を考慮）", "週2日〜、曜日は相談可" ],
    freelance: [ "稼働日は相談して決定" ]
  }.freeze

  # 職種の一覧。annual（年収・万円）/ monthly（月額・万円）/ hourly（時給・円）は、
  # types に含まれる雇用形態の給与の目安（正社員・契約社員は annual、業務委託は monthly、アルバイトは hourly）。
  # types は抽選用なので、同じ値を重ねて出やすさを調整している。
  OCCUPATIONS = [
    # IT・Web
    { title: "Rubyエンジニア", industry: :it, skills: [ "Ruby", "Ruby on Rails", "PostgreSQL", "AWS", "Docker" ],
      duties: "自社Webサービスのバックエンド開発。Ruby on Rails での新機能開発から性能改善、コードレビューまで担当します。",
      requirement: "Ruby on Rails での開発経験1年以上", annual: 450..900, monthly: 60..90,
      types: %w[full_time full_time full_time contract freelance], remote: true, beginner: true },
    { title: "Pythonエンジニア", industry: :it, skills: [ "Python", "Django", "FastAPI", "AWS", "Docker" ],
      duties: "Python を使った Web API と業務システムの開発を担当します。",
      requirement: "Python での開発経験1年以上", annual: 450..900, monthly: 60..90,
      types: %w[full_time full_time full_time contract freelance], remote: true, beginner: true },
    { title: "Javaエンジニア", industry: :it, skills: [ "Java", "Spring Boot", "Oracle", "SQL" ],
      duties: "金融・流通業界向け業務システムの設計・開発・テストを担当します。",
      requirement: "Java での開発経験2年以上", annual: 400..800, monthly: 55..80,
      types: %w[full_time full_time contract freelance], remote: true, beginner: true },
    { title: "PHPエンジニア", industry: :it, skills: [ "PHP", "Laravel", "MySQL", "Linux" ],
      duties: "EC サイトや予約サービスの開発・保守を担当します。",
      requirement: "PHP での開発経験", annual: 380..700, monthly: 50..75,
      types: %w[full_time full_time contract freelance], remote: true, beginner: true },
    { title: "Goエンジニア", industry: :it, skills: [ "Go", "gRPC", "Kubernetes", "マイクロサービス" ],
      duties: "決済や広告配信など、アクセスの多いマイクロサービスを Go で開発します。",
      requirement: "Go またはほかの言語でのバックエンド開発経験3年以上", annual: 550..1000, monthly: 70..100,
      types: %w[full_time full_time contract freelance], remote: true },
    { title: "フロントエンドエンジニア", industry: :it, skills: [ "TypeScript", "React", "Next.js", "Vue.js", "HTML/CSS" ],
      duties: "Web アプリケーションのフロントエンド開発。デザイナーと協力して使いやすい画面を作ります。",
      requirement: "React または Vue.js での開発経験", annual: 450..850, monthly: 60..85,
      types: %w[full_time full_time contract freelance], remote: true, beginner: true },
    { title: "iOSエンジニア", industry: :it, skills: [ "Swift", "SwiftUI", "Xcode" ],
      duties: "自社スマートフォンアプリ（iOS）の設計・開発を担当します。",
      requirement: "Swift での iOS アプリ開発経験", annual: 500..900, monthly: 65..90,
      types: %w[full_time full_time contract freelance], remote: true },
    { title: "Androidエンジニア", industry: :it, skills: [ "Kotlin", "Jetpack Compose", "Android Studio" ],
      duties: "自社スマートフォンアプリ（Android）の設計・開発を担当します。",
      requirement: "Kotlin での Android アプリ開発経験", annual: 500..900, monthly: 65..90,
      types: %w[full_time full_time contract freelance], remote: true },
    { title: "インフラエンジニア", industry: :it, skills: [ "AWS", "Linux", "ネットワーク", "Terraform" ],
      duties: "サーバー・ネットワークの設計構築と運用。オンプレミスからクラウドへの移行案件もあります。",
      requirement: "Linux サーバーの構築・運用経験", annual: 400..800, monthly: 55..80,
      types: %w[full_time full_time contract freelance], remote: true, beginner: true },
    { title: "SRE", industry: :it, skills: [ "AWS", "Kubernetes", "Terraform", "Datadog", "監視" ],
      duties: "サービスの信頼性向上（監視、障害対応の仕組み化、インフラのコード化）を担当します。",
      requirement: "クラウド環境での運用経験3年以上", annual: 600..1100, monthly: 75..110,
      types: %w[full_time full_time contract freelance], remote: true },
    { title: "データベースエンジニア", industry: :it, skills: [ "PostgreSQL", "MySQL", "SQLチューニング", "バックアップ設計" ],
      duties: "データベースの設計、性能チューニング、バックアップとレプリケーションの運用を担当します。",
      requirement: "PostgreSQL または MySQL の運用経験", annual: 500..900, monthly: 65..95,
      types: %w[full_time full_time contract freelance], remote: true },
    { title: "データサイエンティスト", industry: :it, skills: [ "Python", "機械学習", "SQL", "統計", "BigQuery" ],
      duties: "事業データの分析と予測モデルの開発。分析結果をもとに施策を提案します。",
      requirement: "Python・SQL を使ったデータ分析の実務経験", annual: 550..1000, monthly: 70..100,
      types: %w[full_time full_time contract freelance], remote: true },
    { title: "機械学習エンジニア", industry: :it, skills: [ "Python", "PyTorch", "LLM", "生成AI", "MLOps" ],
      duties: "LLM（生成AI）を使った検索・要約機能や、機械学習モデルの開発と運用を担当します。",
      requirement: "機械学習モデルの開発・運用経験", annual: 650..1200, monthly: 80..120,
      types: %w[full_time full_time contract freelance], remote: true },
    { title: "QAエンジニア", industry: :it, skills: [ "テスト設計", "自動テスト", "Playwright", "Selenium" ],
      duties: "テスト計画・設計と、E2E テストの自動化を担当します。",
      requirement: "Web サービスのテスト経験", annual: 400..700, monthly: 50..70,
      types: %w[full_time full_time contract freelance], remote: true, beginner: true },
    { title: "社内SE", industry: :it, skills: [ "ヘルプデスク", "PC・ネットワーク管理", "Microsoft 365", "情報セキュリティ" ],
      duties: "社内の PC・ネットワーク・業務システムの管理と、社員からの問い合わせ対応を担当します。",
      requirement: "PC・ネットワークの基礎知識", annual: 380..650,
      types: %w[full_time full_time full_time contract], beginner: true },
    { title: "セキュリティエンジニア", industry: :it, skills: [ "脆弱性診断", "SOC", "ネットワークセキュリティ", "クラウドセキュリティ" ],
      duties: "脆弱性診断、セキュリティ監視、インシデント対応の仕組みづくりを担当します。",
      requirement: "セキュリティ関連業務の経験", annual: 550..1000, monthly: 70..100,
      types: %w[full_time full_time contract freelance], remote: true },
    { title: "プロジェクトマネージャー", industry: :it, skills: [ "プロジェクト管理", "要件定義", "スクラム", "顧客折衝" ],
      duties: "システム開発プロジェクトの計画・進捗・品質管理を担当します。",
      requirement: "システム開発の PM・PL 経験", annual: 600..1100, monthly: 80..110,
      types: %w[full_time full_time contract freelance], remote: true },
    { title: "プロダクトマネージャー", industry: :it, skills: [ "プロダクト企画", "ユーザーリサーチ", "データ分析", "ロードマップ策定" ],
      duties: "自社サービスの企画から優先順位付け、リリースまでを担当します。",
      requirement: "Web サービスの企画・開発経験", annual: 650..1200, monthly: 80..120,
      types: %w[full_time full_time full_time freelance], remote: true },
    { title: "ITコンサルタント", industry: :consulting, skills: [ "DX推進", "業務改善", "要件定義", "ERP" ],
      duties: "企業の DX 推進や業務システムの導入を、課題の整理から定着まで支援します。",
      requirement: "コンサルティングまたはシステム開発の経験", annual: 600..1400, monthly: 90..140,
      types: %w[full_time full_time full_time freelance], remote: true },
    { title: "エンジニアリングマネージャー", industry: :it, skills: [ "チームマネジメント", "エンジニア採用", "技術選定", "1on1" ],
      duties: "開発チームのマネジメントと、エンジニアの採用・育成、技術方針の策定を担当します。",
      requirement: "開発経験5年以上とマネジメント経験", annual: 900..1500,
      types: %w[full_time], remote: true },

    # クリエイティブ
    { title: "Webデザイナー", industry: :creative, skills: [ "Figma", "Photoshop", "HTML", "CSS" ],
      duties: "Web サイトやバナーのデザイン制作と、HTML・CSS でのコーディングを担当します。",
      requirement: "Web デザインの実務経験", annual: 350..600, monthly: 40..60, hourly: 1300..1800,
      types: %w[full_time full_time contract freelance part_time], remote: true, beginner: true },
    { title: "UI/UXデザイナー", industry: :creative, skills: [ "Figma", "ユーザーリサーチ", "プロトタイピング", "デザインシステム" ],
      duties: "アプリや Web サービスの画面設計と、ユーザー体験の改善を担当します。",
      requirement: "UI デザインの実務経験", annual: 450..800, monthly: 55..80,
      types: %w[full_time full_time contract freelance], remote: true },
    { title: "グラフィックデザイナー", industry: :creative, skills: [ "Illustrator", "Photoshop", "InDesign", "DTP" ],
      duties: "広告・パンフレット・パッケージなど、印刷物のデザイン制作を担当します。",
      requirement: "Illustrator・Photoshop の実務経験", annual: 320..550, monthly: 35..55, hourly: 1200..1600,
      types: %w[full_time full_time contract freelance part_time], beginner: true },
    { title: "動画クリエイター", industry: :creative, skills: [ "Premiere Pro", "After Effects", "YouTube", "撮影" ],
      duties: "企業の PR 動画や YouTube 動画の企画・撮影・編集を担当します。",
      requirement: "動画編集の経験", annual: 300..550, monthly: 30..55, hourly: 1200..1700,
      types: %w[full_time contract freelance part_time], remote: true, beginner: true },
    { title: "Webライター・編集者", industry: :creative, skills: [ "記事作成", "SEO", "編集", "校正" ],
      duties: "Web メディアの記事の企画・執筆・編集を担当します。",
      requirement: "文章作成の経験", annual: 300..500, monthly: 25..45, hourly: 1200..1600,
      types: %w[full_time contract freelance part_time], remote: true, beginner: true },

    # 営業・マーケティング
    { title: "法人営業", industry: :business, skills: [ "提案営業", "新規開拓", "SaaS", "顧客折衝" ],
      duties: "法人のお客様に自社サービスを提案する営業。新規開拓と既存のお客様のフォローを担当します。",
      requirement: "営業経験（業界不問）", annual: 400..800,
      types: %w[full_time full_time full_time contract], beginner: true },
    { title: "ルート営業", industry: :business, skills: [ "既存顧客対応", "提案営業", "普通自動車免許" ],
      duties: "担当エリアの取引先を訪問し、商品の提案と受注対応を行います。",
      requirement: "普通自動車免許", annual: 350..550,
      types: %w[full_time full_time contract], beginner: true },
    { title: "インサイドセールス", industry: :business, skills: [ "電話営業", "オンライン商談", "Salesforce", "リード育成" ],
      duties: "見込みのお客様に電話やオンラインでアプローチし、商談の機会をつくります。",
      requirement: "営業または接客の経験", annual: 350..600,
      types: %w[full_time full_time contract], remote: true, beginner: true },
    { title: "Webマーケター", industry: :business, skills: [ "SEO", "Web広告", "Google Analytics", "SNS運用" ],
      duties: "自社サイトの集客施策（SEO・広告運用・SNS）の企画と効果分析を担当します。",
      requirement: "Web マーケティングの実務経験", annual: 400..750, monthly: 45..70,
      types: %w[full_time full_time contract freelance], remote: true },
    { title: "広報・PR", industry: :business, skills: [ "プレスリリース", "メディアリレーション", "SNS運用" ],
      duties: "プレスリリースの作成、メディア対応、SNS での情報発信を担当します。",
      requirement: "広報またはマーケティングの経験", annual: 400..650,
      types: %w[full_time full_time contract], remote: true },
    { title: "カスタマーサクセス", industry: :it, skills: [ "SaaS", "オンボーディング", "顧客対応", "解約防止" ],
      duties: "導入企業のサービス活用を支援し、継続利用と満足度の向上を図ります。",
      requirement: "顧客対応の経験", annual: 400..650,
      types: %w[full_time full_time contract], remote: true, beginner: true },
    { title: "不動産営業", industry: :real_estate, skills: [ "宅地建物取引士", "賃貸仲介", "売買仲介", "物件案内" ],
      duties: "お部屋探しのお客様への物件紹介・内見の案内から、契約手続きまでを担当します。",
      requirement: "普通自動車免許（宅建の資格があれば優遇）", annual: 400..800,
      types: %w[full_time full_time contract], beginner: true },
    { title: "ファイナンシャルプランナー", industry: :finance, skills: [ "FP資格", "資産運用", "保険", "ライフプラン" ],
      duties: "お客様のライフプランに合わせて、資産運用や保険の見直しを提案します。",
      requirement: "FP2級以上または金融業界での経験", annual: 400..750,
      types: %w[full_time full_time contract], beginner: true },

    # 事務・管理部門
    { title: "経理", industry: :business, skills: [ "月次決算", "年次決算", "簿記2級", "会計ソフト" ],
      duties: "月次・年次決算、支払業務、経費精算のチェックを担当します。",
      requirement: "経理の実務経験または日商簿記2級", annual: 380..650, hourly: 1300..1700,
      types: %w[full_time full_time contract part_time] },
    { title: "人事・採用担当", industry: :business, skills: [ "採用", "労務管理", "研修企画", "面接" ],
      duties: "採用活動（募集から面接調整まで）と労務管理、研修の企画運営を担当します。",
      requirement: "人事・採用の実務経験", annual: 380..650,
      types: %w[full_time full_time contract], remote: true },
    { title: "総務", industry: :business, skills: [ "庶務", "備品管理", "社内イベント運営", "規程管理" ],
      duties: "備品管理、社内イベントの運営、規程の整備など、会社全体を支える業務を担当します。",
      requirement: "事務の経験", annual: 320..500,
      types: %w[full_time full_time contract], beginner: true },
    { title: "一般事務", industry: :business, skills: [ "データ入力", "Excel", "電話応対", "書類作成" ],
      duties: "データ入力、書類作成、電話・来客対応などの事務業務全般を担当します。",
      requirement: "基本的な PC 操作（Word・Excel）", annual: 270..380, hourly: 1050..1350,
      types: %w[full_time contract part_time part_time], beginner: true },
    { title: "営業事務", industry: :business, skills: [ "受発注業務", "見積書作成", "Excel", "電話応対" ],
      duties: "営業担当のサポートとして、受発注・見積書の作成・納期の調整を担当します。",
      requirement: "PC 操作（Excel）", annual: 280..400, hourly: 1100..1400,
      types: %w[full_time contract part_time], beginner: true },
    { title: "法務", industry: :business, skills: [ "契約書レビュー", "コンプライアンス", "株主総会運営", "知的財産" ],
      duties: "契約書の作成・審査、社内規程の整備、社内からの法務相談への対応を担当します。",
      requirement: "企業法務の実務経験", annual: 500..900,
      types: %w[full_time full_time contract], remote: true },

    # 医療・福祉・保育
    { title: "看護師", industry: :medical, skills: [ "正看護師免許", "病棟", "外来", "訪問看護" ],
      duties: "病棟・外来での看護業務を担当します。訪問看護の求人もあります。",
      requirement: "正看護師免許", annual: 400..600, hourly: 1700..2300,
      types: %w[full_time full_time part_time], shift: true },
    { title: "准看護師", industry: :medical, skills: [ "准看護師免許", "外来", "介護施設" ],
      duties: "クリニックや介護施設での看護業務を担当します。",
      requirement: "准看護師免許", annual: 330..480, hourly: 1400..1800,
      types: %w[full_time part_time], shift: true },
    { title: "医師", industry: :medical, skills: [ "医師免許", "内科", "外来", "健診" ],
      duties: "内科外来と健康診断の業務を担当します。",
      requirement: "医師免許", annual: 1200..2000, hourly: 10_000..15_000,
      types: %w[full_time part_time] },
    { title: "薬剤師", industry: :pharmacy, skills: [ "薬剤師免許", "調剤", "服薬指導", "在宅医療" ],
      duties: "調剤薬局での調剤と服薬指導を担当します。在宅医療にも関われます。",
      requirement: "薬剤師免許", annual: 450..700, hourly: 2000..2800,
      types: %w[full_time full_time part_time] },
    { title: "医療事務", industry: :medical, skills: [ "医療事務", "レセプト", "受付", "電子カルテ" ],
      duties: "クリニックの受付・会計・レセプト業務を担当します。",
      requirement: "医療事務の資格があれば優遇", annual: 270..360, hourly: 1050..1300,
      types: %w[full_time part_time part_time], beginner: true },
    { title: "理学療法士", industry: :medical, skills: [ "理学療法士免許", "リハビリ", "訪問リハビリ" ],
      duties: "病院・施設でのリハビリテーション業務を担当します。",
      requirement: "理学療法士免許", annual: 380..520, hourly: 1800..2400,
      types: %w[full_time full_time part_time] },
    { title: "介護職員", industry: :welfare, skills: [ "介護福祉士", "介護職員初任者研修", "身体介護", "夜勤" ],
      duties: "特別養護老人ホームやデイサービスでの介護業務を担当します。",
      requirement: "資格不問（資格取得支援あり）", annual: 300..420, hourly: 1100..1450,
      types: %w[full_time full_time part_time part_time], shift: true, beginner: true },
    { title: "ケアマネジャー", industry: :welfare, skills: [ "介護支援専門員", "ケアプラン作成", "居宅介護支援" ],
      duties: "居宅介護支援事業所で、ケアプランの作成と利用者・ご家族との調整を担当します。",
      requirement: "介護支援専門員の資格", annual: 380..500, hourly: 1500..1800,
      types: %w[full_time full_time part_time] },
    { title: "保育士", industry: :childcare, skills: [ "保育士資格", "0〜5歳児保育", "保育計画" ],
      duties: "認可保育園での保育業務を担当します。少人数制の園もあります。",
      requirement: "保育士資格", annual: 300..420, hourly: 1150..1450,
      types: %w[full_time full_time part_time], shift: true },

    # 製造・建設・物流
    { title: "製造スタッフ", industry: :manufacturing, skills: [ "ライン作業", "検品", "機械オペレーション", "フォークリフト" ],
      duties: "工場での部品の組み立て・検品・機械の操作を担当します。",
      requirement: "特になし", annual: 300..420, hourly: 1150..1450,
      types: %w[full_time contract contract part_time], shift: true, beginner: true },
    { title: "機械設計エンジニア", industry: :manufacturing, skills: [ "CAD", "SolidWorks", "機械設計", "図面作成" ],
      duties: "産業用機械の設計（3D CAD）と試作品の評価を担当します。",
      requirement: "機械設計の実務経験", annual: 450..750,
      types: %w[full_time full_time contract] },
    { title: "品質管理", industry: :manufacturing, skills: [ "品質検査", "ISO9001", "品質改善", "データ分析" ],
      duties: "製品の検査と品質データの分析、改善活動を担当します。",
      requirement: "品質管理の経験または理系の基礎知識", annual: 380..600,
      types: %w[full_time full_time contract], beginner: true },
    { title: "施工管理", industry: :construction, skills: [ "建築施工管理技士", "現場管理", "安全管理", "CAD" ],
      duties: "建築現場の工程・品質・安全・予算の管理を担当します。",
      requirement: "施工管理の経験（資格があれば優遇）", annual: 450..800,
      types: %w[full_time full_time contract], beginner: true },
    { title: "電気工事士", industry: :construction, skills: [ "第二種電気工事士", "配線工事", "設備保守" ],
      duties: "ビル・住宅の電気設備の工事と保守点検を担当します。",
      requirement: "第二種電気工事士", annual: 350..550,
      types: %w[full_time full_time contract] },
    { title: "配送ドライバー", industry: :logistics, skills: [ "普通自動車免許", "中型免許", "ルート配送", "軽貨物" ],
      duties: "決まったルートでの商品の配送を担当します。",
      requirement: "普通自動車免許（AT限定可）", annual: 330..520, monthly: 30..45, hourly: 1200..1500,
      types: %w[full_time contract part_time freelance], beginner: true },
    { title: "倉庫作業スタッフ", industry: :logistics, skills: [ "ピッキング", "梱包", "フォークリフト", "検品" ],
      duties: "物流倉庫での入出荷・ピッキング・梱包作業を担当します。",
      requirement: "特になし", annual: 280..380, hourly: 1100..1400,
      types: %w[full_time contract part_time part_time part_time], shift: true, beginner: true },

    # 販売・飲食・サービス
    { title: "販売スタッフ", industry: :retail, skills: [ "接客", "販売", "在庫管理", "レジ" ],
      duties: "アパレル・雑貨店での接客販売と商品管理を担当します。",
      requirement: "特になし", annual: 280..400, hourly: 1100..1350,
      types: %w[full_time contract part_time part_time part_time], shift: true, beginner: true },
    { title: "店長候補（飲食）", industry: :food, skills: [ "店舗運営", "売上管理", "シフト管理", "スタッフ育成" ],
      duties: "飲食店の運営（売上・人材・衛生管理）を担当し、将来の店長を目指していただきます。",
      requirement: "飲食店での勤務経験", annual: 380..550,
      types: %w[full_time], shift: true, beginner: true },
    { title: "調理スタッフ", industry: :food, skills: [ "調理", "仕込み", "調理師免許", "衛生管理" ],
      duties: "レストランでの仕込み・調理・盛り付けを担当します。",
      requirement: "調理経験（調理師免許があれば優遇）", annual: 280..400, hourly: 1150..1400,
      types: %w[full_time contract part_time part_time], shift: true, beginner: true },
    { title: "ホールスタッフ", industry: :food, skills: [ "接客", "配膳", "レジ", "オーダー対応" ],
      duties: "レストラン・カフェでの接客、配膳、レジ対応を担当します。",
      requirement: "特になし", annual: 260..350, hourly: 1100..1350,
      types: %w[full_time part_time part_time part_time part_time], shift: true, beginner: true },
    { title: "ホテルフロント", industry: :hospitality, skills: [ "接客", "予約管理", "英語", "中国語" ],
      duties: "ホテルのフロントでのチェックイン・チェックアウト対応と予約管理を担当します。",
      requirement: "接客経験（語学力があれば優遇）", annual: 300..430, hourly: 1150..1400,
      types: %w[full_time contract part_time], shift: true, beginner: true },
    { title: "コールセンタースタッフ", industry: :service, skills: [ "電話対応", "問い合わせ対応", "PC入力" ],
      duties: "お客様からの問い合わせへの電話対応と、内容の PC 入力を担当します。",
      requirement: "基本的な PC 操作", annual: 280..380, hourly: 1200..1550,
      types: %w[contract part_time part_time part_time], shift: true, beginner: true },
    { title: "清掃スタッフ", industry: :service, skills: [ "ビル清掃", "ハウスクリーニング", "ホテル清掃" ],
      duties: "オフィスビルやホテルの清掃業務を担当します。",
      requirement: "特になし", annual: 260..340, hourly: 1050..1300,
      types: %w[contract part_time part_time part_time], beginner: true },
    { title: "警備スタッフ", industry: :service, skills: [ "施設警備", "交通誘導", "警備業務検定" ],
      duties: "商業施設・オフィスビルの警備と、イベント会場の交通誘導を担当します。",
      requirement: "特になし（研修あり）", annual: 300..400, hourly: 1150..1400,
      types: %w[full_time contract part_time], shift: true, beginner: true },

    # 教育・その他
    { title: "塾講師", industry: :education, skills: [ "学習指導", "小学生", "中学生", "高校受験" ],
      duties: "小中学生への授業と、進路の相談を担当します。",
      requirement: "指導経験（学生アルバイトの経験も可）", annual: 320..480, hourly: 1500..2300,
      types: %w[full_time part_time part_time], beginner: true },
    { title: "英会話講師", industry: :education, skills: [ "英語", "TOEIC", "英会話", "子ども英語" ],
      duties: "子どもから大人までの英会話レッスンを担当します。オンラインレッスンもあります。",
      requirement: "英語力（TOEIC 800点以上が目安）", annual: 330..500, monthly: 20..35, hourly: 1800..2500,
      types: %w[full_time part_time freelance], remote: true },
    { title: "農業スタッフ", industry: :agriculture, skills: [ "野菜栽培", "収穫", "出荷作業", "普通自動車免許" ],
      duties: "野菜の栽培・収穫・出荷作業を担当します。",
      requirement: "特になし", annual: 280..380, hourly: 1050..1250,
      types: %w[full_time contract part_time], beginner: true }
  ].freeze

  def self.reseed!(now: Time.current)
    offers = build(now: now)
    offers.each { |attributes| JobOffer.new(attributes).validate! }

    JobOffer.transaction do
      JobOffer.delete_all
      offers.each_slice(1_000) { |batch| JobOffer.insert_all!(batch) }
    end

    puts "サンプル求人を #{offers.size} 件作成しました"
  end

  def self.build(now:)
    random = Random.new(RANDOM_SEED)
    companies = COMPANY_NAME_FORMATS.transform_values do |formats|
      NAME_STEMS.sample(COMPANIES_PER_INDUSTRY, random: random).map { |stem| format(formats.sample(random: random), stem) }
    end

    placements = CITIES.keys.product(OCCUPATIONS) * OFFERS_PER_PREFECTURE_AND_OCCUPATION
    EXTRA_OFFERS.each do |prefecture, count|
      count.times { placements << [ prefecture, OCCUPATIONS.sample(random: random) ] }
    end
    remote_occupations = OCCUPATIONS.select { |occupation| occupation[:remote] }
    REMOTE_OFFERS.times { placements << [ nil, remote_occupations.sample(random: random) ] }

    placements.map { |prefecture, occupation| build_offer(occupation, prefecture, companies, random, now) }
  end

  # prefecture が nil ならリモート（全国）の求人にする
  def self.build_offer(occupation, prefecture, companies, random, now)
    employment_type = occupation[:types].sample(random: random)
    features = pick_features(occupation, employment_type, prefecture.nil?, random)
    salary = pick_salary(occupation, employment_type, prefecture, random)
    schedule = schedule_type(occupation, employment_type)
    skill = occupation[:skills].sample(random: random)
    location = prefecture ? "#{prefecture}#{CITIES.fetch(prefecture).sample(random: random)}" : "リモート（全国）"
    title = [
      occupation[:title],
      "#{occupation[:title]}（#{features.first}）",
      "#{occupation[:title]}（#{skill}）",
      "#{occupation[:title]}（#{skill}／#{features.first}）"
    ].sample(random: random)
    requirement = features.include?("未経験歓迎") ? "未経験歓迎（入社後の研修で基礎から学べます）" : occupation[:requirement]

    {
      title: title,
      company_name: companies.fetch(occupation[:industry]).sample(random: random),
      location: location,
      employment_type: employment_type,
      salary_type: salary[:type],
      salary_min: salary[:min],
      salary_max: salary[:max],
      published_at: now - random.rand(60 * 24 * 60 * 60),
      description: <<~TEXT.strip
        【仕事内容】#{occupation[:duties]}
        【雇用形態】#{JobOffer::EMPLOYMENT_TYPE_LABELS.fetch(employment_type)}
        【応募条件】#{requirement}
        【歓迎スキル】#{occupation[:skills].join("、")}
        【給与】#{salary[:text]}
        【勤務地】#{work_place(location, prefecture)}
        【勤務時間】#{WORKING_HOURS.fetch(schedule).sample(random: random)}
        【休日・休暇】#{HOLIDAYS.fetch(schedule).sample(random: random)}
        【待遇・働き方】#{features.join("／")}
      TEXT
    }
  end

  def self.pick_features(occupation, employment_type, remote, random)
    features =
      case employment_type
      when "freelance" then FREELANCE_FEATURES.sample(random.rand(2..3), random: random)
      when "part_time" then PART_TIME_FEATURES.sample(random.rand(3..5), random: random)
      else EMPLOYEE_FEATURES.sample(random.rand(4..6), random: random)
      end
    features += INDUSTRY_PERKS.fetch(occupation[:industry]).sample(random.rand(1..2), random: random) unless employment_type == "freelance"
    features << "正社員登用あり" if employment_type == "contract" && random.rand < 0.5
    features << "リモートワーク可" if occupation[:remote] && !remote && random.rand < 0.5
    features.unshift("未経験歓迎") if occupation[:beginner] && random.rand < 0.5
    features.unshift("フルリモート") if remote
    features.uniq
  end

  # 給与の種別・金額（円）と、仕事内容に載せる表記
  def self.pick_salary(occupation, employment_type, prefecture, random)
    factor = prefecture ? SALARY_FACTORS.fetch(prefecture, DEFAULT_SALARY_FACTOR) : REMOTE_SALARY_FACTOR

    case employment_type
    when "part_time"
      min, max = vary(occupation.fetch(:hourly), factor, 10, random)
      min = [ min, MINIMUM_HOURLY_WAGE ].max
      max = [ max, min + 50 ].max
      { type: "hourly", min: min, max: max, text: "時給#{min.to_fs(:delimited)}円〜#{max.to_fs(:delimited)}円" }
    when "freelance"
      min, max = vary(occupation.fetch(:monthly), REMOTE_SALARY_FACTOR, 1, random)
      { type: "monthly", min: min * 10_000, max: max * 10_000, text: "月額#{min}万〜#{max}万円（稼働日数・スキルにより決定）" }
    else
      min, max = vary(occupation.fetch(:annual), factor, 10, random)
      { type: "annual", min: min * 10_000, max: max * 10_000, text: "年収#{min}万〜#{max}万円（経験・能力を考慮して決定）" }
    end
  end

  # 金額の幅を地域差で補正し、unit 単位で少しばらつかせる
  def self.vary(range, factor, unit, random)
    min = ((range.begin * factor / unit).round + random.rand(-2..2)) * unit
    max = ((range.end * factor / unit).round + random.rand(-2..2)) * unit
    [ min, [ max, min + unit * 5 ].max ]
  end

  def self.schedule_type(occupation, employment_type)
    case employment_type
    when "part_time", "freelance" then employment_type.to_sym
    else occupation[:shift] ? :shift : :office
    end
  end

  # 勤務地に地方名を添えて、"関西" などのキーワードでも当たるようにする
  def self.work_place(location, prefecture)
    return "リモート（全国どこからでも勤務できます）" unless prefecture

    area = JobOffer::AREAS.find { |_name, prefectures| prefectures.include?(prefecture) }&.first
    area ? "#{location}（#{area}エリア）" : location
  end
end

SampleJobOffers.reseed!
