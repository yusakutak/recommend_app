require "test_helper"
require "minitest/mock"

# HotPepperへの問い合わせ内容と、アプリ側での絞り込みの確認（実際のAPIは呼ばない）
class HotpepperClientTest < ActiveSupport::TestCase
  SHOPS = [
    { "id" => "J1", "name" => "全面禁煙の店", "non_smoking" => "全面禁煙" },
    { "id" => "J2", "name" => "一部禁煙の店", "non_smoking" => "一部禁煙" },
    { "id" => "J3", "name" => "喫煙可の店", "non_smoking" => "禁煙席なし" }
  ].freeze

  # request（HotPepperへの1回の問い合わせ）を差し替え、渡されたパラメータを記録する
  def search_with(**conditions)
    sent = []
    result = HotpepperClient.stub(:request, ->(params) { sent << params; SHOPS }) do
      HotpepperClient.search(**conditions)
    end
    [ result, sent ]
  end

  test "人数を指定すると、宴会で入れる人数（party_capacity）で絞るよう問い合わせる" do
    _result, sent = search_with(keyword: "渋谷", party_size: 10)
    assert_equal 10, sent.first[:party_capacity]
  end

  test "人数を指定しなければ party_capacity は送らない" do
    _result, sent = search_with(keyword: "渋谷")
    assert_nil sent.first[:party_capacity]
  end

  test "喫煙席ありは、APIには送らず、全面禁煙の店を除く" do
    result, sent = search_with(keyword: "渋谷", features: [ "smoking" ])
    assert_not sent.first.key?(:smoking)
    assert_equal [ "一部禁煙の店", "喫煙可の店" ], result.map { |shop| shop["name"] }
  end

  test "禁煙席ありはAPIの条件（non_smoking=1）で絞る" do
    _result, sent = search_with(keyword: "渋谷", features: [ "non_smoking", "private_room" ])
    assert_equal 1, sent.first[:non_smoking]
    assert_equal 1, sent.first[:private_room]
  end

  test "ジャンルを複数選ぶと、ジャンルごとに問い合わせる" do
    _result, sent = search_with(keyword: "渋谷", genre_codes: [ "G001", "G004" ])
    assert_equal [ "G001", "G004" ], sent.map { |params| params[:genre] }
  end
end
