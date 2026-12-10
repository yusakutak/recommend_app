module ApplicationHelper
  def full_title(page_title = "")
    base_title = "Recommend App"
    if page_title.empty?
      base_title
    else
      "#{page_title} | #{base_title}"
    end
  end

  # 店のページなどに出す「← 〇〇へ」の戻り先の名前（back_path が無いときは検索画面）
  def back_link_label(path)
    case path
    when %r{\A/groups/\d+} then "グループのおすすめへ"
    when %r{\A/mypage} then "マイページへ"
    else "検索結果へ"
    end
  end
end
