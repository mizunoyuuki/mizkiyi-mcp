# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

# 検索を試すためのサンプル求人（すべて架空）を入れる。開発環境以外では SAMPLE_JOB_OFFERS=1 のときだけ
load Rails.root.join("db/seeds/job_offers.rb") if Rails.env.development? || ENV["SAMPLE_JOB_OFFERS"] == "1"
