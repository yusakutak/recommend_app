require "net/http"
require "json"

# HotPepperグルメサーチAPIと連携
# APIキーは Rails.application.credentials.dig(:hotpepper, :api_key) 
class HotpepperClient
  ENDPOINT = URI("https://webservice.recruit.co.jp/hotpepper/gourmet/v1/")

  # HotPepper予算マスタAPIから取得した実際のコード　https://webservice.recruit.co.jp/hotpepper/budget/v1/?key=sample
  BUDGET_OPTIONS = [
    [ "～1000円", "B010" ],
    [ "1001～1500円", "B011" ],
    [ "1501～2000円", "B001" ],
    [ "2001～3000円", "B002" ],
    [ "3001～4000円", "B003" ],
    [ "4001～5000円", "B008" ],
    [ "5001円～", "B015" ]
  ].freeze

  # こだわり条件（画面の表示名, パラメータ名）。指定するとその条件を満たす店だけに絞る
  FEATURE_OPTIONS = [
    [ "個室あり", "private_room" ],
    [ "禁煙席あり", "non_smoking" ],
    [ "喫煙席あり", "smoking" ],
    [ "飲み放題", "free_drink" ],
    [ "食べ放題", "free_food" ]
  ].freeze

  # HotPepperのAPIにそのまま渡せるこだわり条件（「喫煙席あり」はAPIに条件が無いので含めない）
  API_FEATURES = %w[private_room non_smoking free_drink free_food].freeze

  # 「喫煙席あり」はAPIで絞れないため、各店の禁煙情報（non_smoking）を見てアプリ側で絞る
  # APIが返す値は「全面禁煙」「一部禁煙」「禁煙席なし」の3種類。全面禁煙以外なら喫煙できる席がある
  SMOKING_ALLOWED_VALUES = [ "一部禁煙", "禁煙席なし" ].freeze

  # 人数指定の上限（HotPepperの party_capacity に渡す。入力ミスで極端な値が来ても丸める）
  MAX_PARTY_SIZE = 200

  # 時間帯（HotPepperには任意の時刻で絞る機能が無いため、用意されている2種類のフラグを使う）
  TIME_OPTIONS = [
    [ "指定なし", "" ],
    [ "ランチ営業あり", "lunch" ],
    [ "23時以降も営業", "midnight" ]
  ].freeze

  class ApiError < StandardError; end

  # HotPepperを検索し、結果をRestaurantとしてキャッシュ保存したうえで、
  # 今回の検索結果の並び順のまま返す（一覧表示にはこの戻り値をそのまま使う）
  def self.import_and_search(count: 20, **conditions)
    shops = search(count: count, **conditions)
    shops.map { |shop| upsert_restaurant(shop) }
  end

  # HotPepperグルメサーチAPIを呼び出し、店舗情報の配列（APIの生データ）を返す
  # ・keyword   : 店名・エリア名など（HotPepper側があいまい検索してくれる）
  # ・features  : FEATURE_OPTIONSのパラメータ名の配列
  # ・time      : TIME_OPTIONSのパラメータ名
  # ・party_size: 人数。宴会で入れる最大人数（party_capacity）がこの人数以上の店に絞る
  # ・genre_codes が複数の場合はジャンルごとに問い合わせて結果をまとめる
  #   （HotPepper側のgenreパラメータで確実に絞れるのは1コードずつのため）。
  #   この場合 count は「1ジャンルあたりの件数」になる
  def self.search(keyword: nil, genre_codes: [], budget_code: nil, features: [], time: nil, party_size: nil, count: 20)
    genre_codes = Array(genre_codes).reject(&:blank?)
    features = Array(features)

    params = {
      keyword: keyword.presence,
      budget: budget_code.presence,
      party_capacity: party_size.to_i.positive? ? party_size.to_i.clamp(1, MAX_PARTY_SIZE) : nil,
      count: count
    }

    features.each do |feature|
      params[feature.to_sym] = 1 if API_FEATURES.include?(feature)
    end

    allowed_times = TIME_OPTIONS.map(&:last).reject(&:blank?)
    params[time.to_sym] = 1 if allowed_times.include?(time)

    shops =
      if genre_codes.size <= 1
        request(params.merge(genre: genre_codes.first))
      else
        genre_codes.flat_map { |code| request(params.merge(genre: code)) }.uniq { |shop| shop["id"] }
      end

    shops = shops.select { |shop| SMOKING_ALLOWED_VALUES.include?(shop["non_smoking"]) } if features.include?("smoking")
    shops
  end

  # HotPepperへ1回問い合わせて店舗の配列を返す
  def self.request(params)
    api_key = Rails.application.credentials.dig(:hotpepper, :api_key)
    raise ApiError, "HotPepper APIキーが設定されていません（credentials:edit で hotpepper.api_key を設定してください）" if api_key.blank?

    uri = ENDPOINT.dup
    uri.query = URI.encode_www_form(params.merge(key: api_key, format: "json").compact)

    response = Net::HTTP.get_response(uri)
    raise ApiError, "HotPepper APIへのリクエストに失敗しました（status: #{response.code}）" unless response.is_a?(Net::HTTPSuccess)

    body = JSON.parse(response.body)

    if (api_errors = body.dig("results", "error"))
      raise ApiError, api_errors.map { |e| e["message"] }.join(" / ")
    end

    body.dig("results", "shop") || []
  end
  private_class_method :request

  # APIレスポンス1件をRestaurantとして保存（shop_idで重複防止、既存分も最新情報に更新）
  def self.upsert_restaurant(shop)
    category = Category.find_by(code: shop.dig("genre", "code")) || Category.find_by(code: "G015")

    restaurant = Restaurant.find_or_initialize_by(shop_id: shop["id"])
    restaurant.name = shop["name"]
    restaurant.category = category
    restaurant.address = shop["address"]
    restaurant.latitude = shop["lat"]
    restaurant.longitude = shop["lng"]
    restaurant.image_url = shop.dig("photo", "pc", "l") || shop.dig("photo", "pc", "m")
    restaurant.detail_json = {
      catch: shop["catch"],
      genre_catch: shop.dig("genre", "catch"),
      budget: shop.dig("budget", "name"),
      budget_average: shop.dig("budget", "average"),
      open: shop["open"],
      close: shop["close"],
      access: shop["access"],
      capacity: shop["capacity"],
      party_capacity: shop["party_capacity"],
      card: shop["card"],
      non_smoking: shop["non_smoking"],
      private_room: shop["private_room"],
      free_drink: shop["free_drink"],
      free_food: shop["free_food"],
      parking: shop["parking"],
      child: shop["child"],
      wifi: shop["wifi"],
      hotpepper_url: shop.dig("urls", "pc")
    }.compact.to_json
    restaurant.save!
    restaurant
  end
end
