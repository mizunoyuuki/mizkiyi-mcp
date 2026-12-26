class JobOffer < ApplicationRecord
  EMPLOYMENT_TYPE_LABELS = {
    "full_time" => "正社員",
    "contract" => "契約社員",
    "part_time" => "アルバイト・パート",
    "freelance" => "業務委託"
  }.freeze

  SALARY_TYPE_LABELS = {
    "annual" => "年収",
    "monthly" => "月額",
    "hourly" => "時給"
  }.freeze

  # 勤務地を地方名で探すための対応表。"関西" などが来たら、含まれる都道府県で絞り込む
  AREAS = {
    "東北" => %w[青森県 岩手県 宮城県 秋田県 山形県 福島県],
    "関東" => %w[茨城県 栃木県 群馬県 埼玉県 千葉県 東京都 神奈川県],
    "首都圏" => %w[東京都 神奈川県 埼玉県 千葉県],
    "北陸" => %w[新潟県 富山県 石川県 福井県],
    "甲信越" => %w[山梨県 長野県 新潟県],
    "東海" => %w[岐阜県 静岡県 愛知県 三重県],
    "中部" => %w[新潟県 富山県 石川県 福井県 山梨県 長野県 岐阜県 静岡県 愛知県],
    "関西" => %w[滋賀県 京都府 大阪府 兵庫県 奈良県 和歌山県],
    "近畿" => %w[三重県 滋賀県 京都府 大阪府 兵庫県 奈良県 和歌山県],
    "中国" => %w[鳥取県 島根県 岡山県 広島県 山口県],
    "四国" => %w[徳島県 香川県 愛媛県 高知県],
    "九州" => %w[福岡県 佐賀県 長崎県 熊本県 大分県 宮崎県 鹿児島県],
    "九州・沖縄" => %w[福岡県 佐賀県 長崎県 熊本県 大分県 宮崎県 鹿児島県 沖縄県]
  }.freeze

  # 1 回の検索で使うキーワード数の上限（長すぎる入力で重いクエリにならないように）
  MAX_KEYWORDS = 10

  # 給与を年収に換算した額（上限、なければ下限）が指定額以上か。時給の求人は NULL になり対象外
  MIN_ANNUAL_SALARY_CONDITION = <<~SQL.squish.freeze
    (CASE job_offers.salary_type
       WHEN 'annual' THEN COALESCE(job_offers.salary_max, job_offers.salary_min)
       WHEN 'monthly' THEN COALESCE(job_offers.salary_max, job_offers.salary_min) * 12
     END) >= ?
  SQL

  enum :employment_type, EMPLOYMENT_TYPE_LABELS.keys.index_by(&:to_sym), validate: true
  enum :salary_type, SALARY_TYPE_LABELS.keys.index_by(&:to_sym), prefix: :salary, validate: { allow_nil: true }

  validates :title, :company_name, :location, :published_at, presence: true
  validates :salary_type, presence: true, if: -> { salary_min || salary_max }
  validates :salary_min, :salary_max, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
  validates :salary_max, comparison: { greater_than_or_equal_to: :salary_min }, if: -> { salary_min && salary_max }

  # 条件に合う求人を新着順で返す。条件はすべて省略でき、指定したものだけで絞り込む。
  #
  # keyword           - タイトル・会社名・勤務地・仕事内容への部分一致。空白区切りで AND 検索
  # location          - 勤務地。"東京" や "札幌市" は部分一致、"関西" などの地方名は AREAS で都道府県に展開
  # employment_type   - "full_time" / "contract" / "part_time" / "freelance"
  # min_annual_salary - 希望年収（円）。月額は 12 倍して比べる。時給の求人は対象外
  def self.search(keyword: nil, location: nil, employment_type: nil, min_annual_salary: nil)
    relation = all

    keyword.to_s.split(/[[:space:]]+/).compact_blank.first(MAX_KEYWORDS).each do |word|
      relation = relation.where("job_offers.search_text ILIKE ?", "%#{sanitize_sql_like(word)}%")
    end
    relation = relation.located_in(location) if location.present?
    relation = relation.where(employment_type: employment_type) if employment_type.present?
    relation = relation.where(MIN_ANNUAL_SALARY_CONDITION, min_annual_salary) if min_annual_salary.present?

    relation.order(published_at: :desc, id: :desc)
  end

  def self.located_in(location)
    name = location.strip

    if (prefectures = AREAS[name.delete_suffix("地方").delete_suffix("エリア")])
      where(prefectures.map { |prefecture| arel_table[:location].matches("#{prefecture}%") }.reduce(:or))
    else
      where("job_offers.location ILIKE ?", "%#{sanitize_sql_like(name)}%")
    end
  end

  def employment_type_label
    EMPLOYMENT_TYPE_LABELS[employment_type]
  end

  # 例: "年収500万〜800万円" / "月額60万円〜" / "時給1,200〜1,500円" / "応相談"
  def salary_label
    return "応相談" if salary_type.nil? || (salary_min.nil? && salary_max.nil?)

    label = SALARY_TYPE_LABELS.fetch(salary_type)
    min = salary_min && format_amount(salary_min)
    max = salary_max && format_amount(salary_max)

    if min && max
      "#{label}#{min}〜#{max}円"
    elsif min
      "#{label}#{min}円〜"
    else
      "#{label}〜#{max}円"
    end
  end

  private
    # 時給はそのまま（1,200）、年収・月額は万円単位（500万）で表す
    def format_amount(yen)
      if salary_hourly?
        yen.to_fs(:delimited)
      else
        "#{ActiveSupport::NumberHelper.number_to_rounded(yen / 10_000.0, precision: 1, strip_insignificant_zeros: true)}万"
      end
    end
end
