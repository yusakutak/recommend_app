require "test_helper"

# キーワード検索で、関係ない店を除くための判定（Restaurant#matches_keyword?）
class RestaurantTest < ActiveSupport::TestCase
  def build_restaurant(name:, category: categories(:one), address: "東京都渋谷区道玄坂1-1", **detail)
    Restaurant.new(name: name, category: category, address: address, detail_json: detail.to_json)
  end

  test "店名にキーワードを含む店は残す" do
    assert build_restaurant(name: "うに to いくら 渋谷店").matches_keyword?("うに")
  end

  test "店名・キャッチコピー・ジャンル説明のどこにも無い店は除く（「うに」で牛肉の店が出る問題）" do
    restaurant = build_restaurant(name: "にく楽 新宿本店", catch: "黒毛和牛の食べ放題", genre_catch: "新宿 肉宴会 個室")
    assert_not restaurant.matches_keyword?("うに")
  end

  test "キャッチコピーやジャンル説明に含まれていれば残す" do
    assert build_restaurant(name: "海王", catch: "朝獲れ生うにの丼").matches_keyword?("うに")
    assert build_restaurant(name: "鮨 一", genre_catch: "江戸前寿司とお酒").matches_keyword?("寿司")
  end

  test "エリア名・駅名での検索も残す（住所・アクセスで判定）" do
    restaurant = build_restaurant(name: "鳥じゅん", access: "JR品川駅港南口徒歩3分")
    assert restaurant.matches_keyword?("渋谷")
    assert restaurant.matches_keyword?("品川")
  end

  test "スペース区切りの単語は全部含む必要がある" do
    restaurant = build_restaurant(name: "うに to いくら 渋谷店")
    assert restaurant.matches_keyword?("うに　渋谷")
    assert_not restaurant.matches_keyword?("うに 新宿")
  end

  test "エリア：住所かアクセスにエリア名を含む店だけを、そのエリアの店とみなす" do
    assert build_restaurant(name: "A", address: "東京都武蔵野市吉祥寺本町1-1").in_area?("吉祥寺")
    assert build_restaurant(name: "B", address: "東京都武蔵野市御殿山1-2-1", access: "JR吉祥寺駅南口徒歩3分").in_area?("吉祥寺")
    assert_not build_restaurant(name: "C", address: "東京都目黒区自由が丘1-12-6", catch: "吉祥寺で人気の味").in_area?("吉祥寺")
    assert build_restaurant(name: "D", address: "東京都目黒区自由が丘1-12-6").in_area?("")
  end

  test "全角・半角、大文字・小文字の違いは同じとみなす" do
    restaurant = build_restaurant(name: "スシ処 ＢＡＲ")
    assert restaurant.matches_keyword?("bar")
    assert restaurant.matches_keyword?("ｽｼ")
  end

  test "短いひらがなの語は、ひらがなの単語の途中に偶然含まれていても一致させない" do
    # 本番で実際に誤ヒットしていた例
    assert_not build_restaurant(name: "焼肉 ワギュウニクジョウ").matches_keyword?("うに")
    assert_not build_restaurant(name: "夜カフェ", genre_catch: "折り紙のように楽しめるダイニング").matches_keyword?("うに")
    assert_not build_restaurant(name: "牛舎", catch: "ぎゅうにくとぎゅうにゅうの店").matches_keyword?("うに")
  end

  test "短いひらがなの語でも、単語の先頭なら一致する" do
    assert build_restaurant(name: "星夜の宴", catch: "珍味と国産生うに").matches_keyword?("うに")
    assert build_restaurant(name: "照", catch: "酒の相性◎ うにくや特上肉寿司").matches_keyword?("うに")
    assert build_restaurant(name: "十方", genre_catch: "海鮮/本鮪/うに/宴会").matches_keyword?("うに")
    assert build_restaurant(name: "おすし処 まる").matches_keyword?("すし")
  end

  # ---- 一覧のカードに出す情報 ----
  test "飲み放題・食べ放題・個室が「あり」の店はしるしを出す" do
    restaurant = build_restaurant(name: "A", free_drink: "あり ：2時間飲み放題1500円", free_food: "なし", private_room: "あり")
    assert_equal %w[飲み放題 個室], restaurant.feature_labels
  end

  test "飲み放題の説明文だけを取り出す" do
    assert_equal "2時間飲み放題1500円", build_restaurant(name: "A", free_drink: "あり ：2時間飲み放題1500円").free_drink_note
    assert_equal "コース利用時", build_restaurant(name: "B", free_drink: "あり：コース利用時").free_drink_note
    assert_nil build_restaurant(name: "C", free_drink: "あり").free_drink_note
    assert_nil build_restaurant(name: "D", free_drink: "なし").free_drink_note
  end

  test "予算とアクセスは情報が無ければnil" do
    restaurant = build_restaurant(name: "A", budget: "3001～4000円", access: "新宿駅徒歩3分")
    assert_equal "3001～4000円", restaurant.budget_label
    assert_equal "新宿駅徒歩3分", restaurant.access
    assert_nil build_restaurant(name: "B").budget_label
    assert_nil build_restaurant(name: "B").access
  end
end
