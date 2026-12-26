class CreateJobOffers < ActiveRecord::Migration[8.1]
  def change
    # 日本語の部分一致検索（ILIKE '%...%'）を GIN 索引で速くするため
    enable_extension "pg_trgm"

    create_table :job_offers do |t|
      t.string :title, null: false
      t.string :company_name, null: false
      t.text :description, null: false, default: ""
      t.string :location, null: false
      t.string :employment_type, null: false
      t.string :salary_type, comment: "annual（年収）/ monthly（月額）/ hourly（時給）"
      t.integer :salary_min, comment: "給与の下限（円）。単位は salary_type による"
      t.integer :salary_max, comment: "給与の上限（円）。単位は salary_type による"
      t.datetime :published_at, null: false

      # キーワード検索の対象をまとめた生成列。行の保存時に PostgreSQL が自動で更新する
      t.virtual :search_text, type: :text, stored: true,
        as: "title::text || ' ' || company_name::text || ' ' || location::text || ' ' || description"

      t.timestamps
    end

    add_index :job_offers, :search_text, using: :gin, opclass: :gin_trgm_ops
    add_index :job_offers, :published_at
  end
end
