# recommend_app（今日の食事決め太郎）

> このセクションは「どのフォルダ・ファイルに何が入っているか」チェック用

## 📁 トップレベルの構成

- `app/` — アプリ本体のコード（コントローラ・モデル・ビューなど）。普段の開発で一番よく触る場所
- `config/` — アプリの設定ファイル一式（ルーティング、DB接続設定、APIキーなど）
- `db/` — データベースの設計情報（マイグレーション・スキーマ）と初期データ
- `storage/` — 実際のデータベースファイル（SQLite）本体が入っている場所
- `lib/tasks/` — 自作のrakeタスク（独自コマンド）置き場
- `test/` — 自動テストのコード
- `public/` — 404ページなど静的ファイル
- `bin/` — `bin/rails`や`bin/setup`などの実行スクリプト
- `script/` — その他の補助スクリプト置き場（現状ほぼ空）
- `log/` — アプリ実行時のログファイルが出力される場所
- `tmp/` — キャッシュやpidファイルなどの一時ファイル置き場
- `vendor/` — 外部ライブラリを手動で置く場所（現状未使用）
- `node_modules/` — JavaScript系パッケージの実体（yarn/npmでインストールされたもの）
- `.github/` — GitHub Actions（CI、自動テスト実行）の設定
- `deploy/` — 本番サーバー（Google Compute Engine）用の構成・スクリプト（詳細は下の「本番環境とデプロイ」参照）
- `.kamal/` — Kamalというデプロイツールの設定・フックスクリプト（※現在の本番デプロイでは未使用）
- `.ruby-lsp/` — エディタのRuby言語サーバーのキャッシュ。消しても自動で再生成される
- `.json/` — Claude Code（AIアシスタント）のローカル権限設定置き場
- `Gemfile` / `Gemfile.lock` — 使用しているRubyのgem（ライブラリ）の一覧とバージョン固定情報
- `package.json` / `yarn.lock` — 使用しているJS系パッケージの一覧とバージョン固定情報
- `Dockerfile` / `.dockerignore` — 本番環境用のDockerイメージ定義
- `.gcloudignore` — Cloud Buildにソースを送るとき、送らないファイル（`master.key`・`deploy/.env`・資料類など）の一覧
- `config.ru` — Rackサーバー起動用の設定ファイル（通常は触らない）
- `Rakefile` — rakeコマンドの読み込み設定（通常は触らない）
- `Guardfile` — ファイル変更を監視して自動でテストを実行する`guard`の設定
- `.rubocop.yml` — Rubyのコードスタイルを自動チェックする`rubocop`の設定
- `.ruby-version` — このプロジェクトで使うRubyのバージョン指定
- `ER図.drawio` — draw.ioで開けるER図（2026/12/10 に `db/schema.rb` に合わせて作り直した。messagesテーブルの削除、user_activitiesの追加、ログイン記録・レビューの3項目などを反映）
- `ER.xml` / `ER図.xlsx` / `テーブル定義書.xlsx` — 以前に作図ツールで作ったER図・テーブル定義書（※古いままなので、正確な構造は `ER図.drawio`・後述の図・`db/schema.rb` を見る）
- `中間発表スライド.html` — 中間発表用に作ったスライド

## 📁 app/ 配下の詳細

### app/controllers/ — リクエストを受けて処理する窓口
- `application_controller.rb` — 全コントローラの親クラス（共通処理を書く場所）
- `survey_controller.rb` — アプリの主要機能がほぼ全部ここに集まっている（トップページ、マイページ、アンケートフォーム、フレンド一覧、グループ一覧・チャット、飲食店検索、飲食店詳細、訪問履歴）
- `users_controller.rb` — 他ユーザーの嗜好パラメータ閲覧（フレンドのみ閲覧可）
- `relationships_controller.rb` — フレンド申請の送信・承認・解除
- `users/` — Devise（認証gem）用にカスタマイズしたログイン・新規登録・パスワード再発行などのコントローラ一式

### app/models/ — データとそのルールを表すクラス（詳細は下の「テーブルとリレーション」参照）
- `application_record.rb` — 全モデルの親クラス
- `user.rb`, `category.rb`, `group.rb`, `group_membership.rb`, `message.rb`, `preference.rb`, `relationship.rb`, `restaurant.rb`, `review.rb`, `visit_history.rb`

### app/services/ — 外部APIや複雑な計算処理をまとめたクラス
コントローラやモデルに直接書くには複雑すぎる処理の置き場（Railsの標準ディレクトリではなく、このプロジェクトで追加した置き場所）
- `hotpepper_client.rb` — HotPepperグルメサーチAPI（外部の飲食店検索API）を呼び出して、結果を`Restaurant`としてDBに保存するクラス
- `recommend_score.rb` — おすすめ度を計算するクラス。個人向けは「アンケートで答えた好み評価×20=マッチ率%」、グループ向けは「平均 − λ × 標準偏差」（λは人数で決まる。メンバーの誰か1人でも「嫌い・アレルギー」なジャンルは0点にする）でスコアを出し、上位ジャンルに属する飲食店を返す

### app/views/ — 画面のHTML（ERBテンプレート）
- `survey/` — 実際に使われている画面一式（トップ（説明）・マイページ・アンケート・フレンド・グループ・検索・飲食店詳細・訪問履歴）
- `users/` — Deviseのログイン・登録・パスワード再発行画面、および`users_controller#show`用のテンプレート
- `layouts/` — 全画面共通のヘッダーやHTMLの土台
- `devise/` — ⚠️ 現在未使用。`rails g devise:views`コマンドで自動生成されたデフォルトのテンプレート。実際はコントローラが`users`名前空間を使っているため読み込まれていない
- `foods/` — ⚠️ 現在未使用。どのコントローラ・ルーティングからも参照されていない、開発初期の試行錯誤の残骸と思われるフォルダ。削除しても動作に影響しない

### app/javascript/ — フロントエンドのJS（Stimulus）
- `application.js` — JSのエントリーポイント
- `controllers/` — Stimulusコントローラ（`hello_controller.js`はRails標準の雛形サンプルで実質未使用）

### app/helpers/, app/jobs/, app/mailers/ — Rails標準の雛形（現状ほぼ空）
- `application_helper.rb`, `survey_helper.rb`, `users_helper.rb` — ビューで使う補助メソッド置き場
- `application_job.rb` — 非同期処理（ActiveJob）の親クラス。まだ具体的なジョブは未実装
- `application_mailer.rb` — メール送信の親クラス。Deviseのパスワード再発行メールなどが利用

### app/assets/ — CSS・画像
- `stylesheets/application.css`, `stylesheets/custom.scss` — 見た目のスタイル定義
- `images/` — 画像置き場（現状空）

## ⚙️ config/ 配下の重要ファイル

- `routes.rb` — URLとコントローラの対応表（例：`/search` → `survey#search`）
- `database.yml` — どのDBファイルを使うか定義（詳細は次のセクション）
- `credentials.yml.enc` + `master.key` — 暗号化されたAPIキーの金庫と、それを開ける鍵。`master.key`は`.gitignore`済みでGit管理対象外
- `environments/` — development（開発）・test（テスト）・production（本番）ごとの設定差分
- `initializers/devise.rb` — 認証（Devise）の詳細設定
- `storage.yml` — Active Storage（ファイルアップロード機能）の保存先設定。現状この機能自体は未使用
- `puma.rb` — Webサーバー（Puma）の設定
- `importmap.rb` — JSライブラリの読み込み設定（node_modulesをバンドルせずブラウザに直接読み込ませる仕組み）

## 🗄️ データベースの実体はどこにある？

- 使っているDBは**SQLite**（`config/database.yml`で指定）。本番用のサーバー（MySQLやPostgreSQLのような別プロセス）は立てておらず、ファイル1つがDBそのもの
- 実データファイルは以下の場所にある。普段ブラウザで操作しているデータは全部これらのファイルの中身
  - `storage/development.sqlite3` — 開発環境（`rails server`で動かしている時）のデータ
  - `storage/test.sqlite3` — テスト実行時だけ使われる使い捨てのデータ
- テーブルの「設計変更履歴」は`db/migrate/`配下に時系列で並んでいる（例：いつ`restaurants`テーブルに`image_url`カラムを追加したか、など1ファイル＝1回の変更）
- `db/schema.rb` — 全マイグレーションを適用した「今の最終形」を1ファイルにまとめたもの。**実際のテーブル構造を確認したいときはここを見るのが一番正確**
- `db/seeds.rb` — `bin/rails db:seed`で投入される初期データ。HotPepper APIの「ジャンルマスタ」17種類（居酒屋・和食・ラーメン…）を`categories`テーブルに登録する

中身を直接のぞきたいときはターミナルで以下を実行するとSQLiteに接続できる：
```
bin/rails dbconsole
```

## 🔗 テーブルとリレーション（`db/schema.rb`に準拠した正確な構造）

```mermaid
erDiagram
    USERS ||--o{ PREFERENCES : "好みを回答する"
    CATEGORIES ||--o{ PREFERENCES : "回答の対象になる"
    CATEGORIES ||--o{ RESTAURANTS : "店を分類する"
    USERS ||--o{ RELATIONSHIPS : "申請する（follower）"
    USERS ||--o{ RELATIONSHIPS : "申請される（followed）"
    USERS ||--o{ REVIEWS : "投稿する"
    RESTAURANTS ||--o{ REVIEWS : "評価される"
    USERS ||--o{ VISIT_HISTORIES : "訪問を記録する"
    RESTAURANTS ||--o{ VISIT_HISTORIES : "訪問される"
    USERS ||--o{ GROUP_MEMBERSHIPS : "参加する"
    GROUPS ||--o{ GROUP_MEMBERSHIPS : "メンバーを持つ"
    USERS ||--o{ USER_ACTIVITIES : "利用した日を記録する"

    USERS {
        integer id PK
        string user_code UK "ユーザーID（画面表示・ログイン用、変更不可）"
        string email UK "ログイン・パスワード再設定用"
        string encrypted_password "bcryptでハッシュ化（Devise）"
        string reset_password_token UK "パスワード再設定用（Devise）"
        datetime reset_password_sent_at
        datetime remember_created_at "ログイン状態の保存（Devise）"
        integer sign_in_count "ログイン回数（Devise trackable・実験用）"
        datetime current_sign_in_at "今回のログイン日時"
        datetime last_sign_in_at "前回のログイン日時"
    }

    USER_ACTIVITIES {
        integer id PK
        integer user_id FK
        date used_on "アプリを使った日（日本時間・1日1行）"
    }

    CATEGORIES {
        integer id PK
        string category "ジャンル名（例：ラーメン）"
        string code UK "HotPepperのジャンルコード（例：G013）"
    }

    PREFERENCES {
        integer id PK
        integer user_id FK
        integer category_id FK
        integer preference "1〜5（1は嫌い・アレルギー）"
    }

    RELATIONSHIPS {
        integer id PK
        integer follower_id FK "申請した側のユーザー"
        integer followed_id FK "申請された側のユーザー"
        string status "pending（承認待ち）/ accepted（フレンド）"
    }

    RESTAURANTS {
        integer id PK
        string shop_id UK "HotPepperの店舗ID"
        string name
        integer category_id FK
        string address
        float latitude
        float longitude
        string phone "未使用"
        text description "未使用"
        string image_url
        text detail_json "キャッチコピー・予算・営業時間・禁煙・宴会人数などをJSONで保存"
    }

    REVIEWS {
        integer id PK
        integer user_id FK "user_idとrestaurant_idの組は重複不可"
        integer restaurant_id FK
        integer rating "総合★1〜5（おすすめの補正に使う）"
        integer taste_rating "味★1〜5（任意）"
        integer speed_rating "スピード★1〜5（任意）"
        integer atmosphere_rating "雰囲気★1〜5（任意）"
        text taste_comment "200文字以内"
        text speed_comment "200文字以内"
        text atmosphere_comment "200文字以内"
    }

    VISIT_HISTORIES {
        integer id PK
        integer user_id FK
        integer restaurant_id FK
        date visited_on "同じ日・同じ店は1件"
    }

    GROUPS {
        integer id PK
        string name
        text description
    }

    GROUP_MEMBERSHIPS {
        integer id PK
        integer group_id FK "group_idとuser_idの組は重複不可"
        integer user_id FK
    }
```

### リレーションの読み方（初学者向け）
- `USERS ||--o{ PREFERENCES` は「1人のユーザーは複数のPreference（好み回答）を持てるが、1つのPreferenceは1人のユーザーにしか属さない」という意味（1対多）
- `RELATIONSHIPS`はフレンド機能のための中間テーブルで、`follower_id`（申請した人）と`followed_id`（申請された人）という2つの`user_id`を持つ。1つのテーブルで双方向の関係を表すため、`User`モデル側では`active_relationships`（自分が送った側）と`passive_relationships`（自分が受け取った側）という2つの名前で区別している
- `GROUP_MEMBERSHIPS`は`users`と`groups`の多対多（1ユーザーが複数グループに入れて、1グループに複数ユーザーがいる）を実現するための中間テーブル
- `PREFERENCES`も同様に`users`と`categories`の多対多を仲介する中間テーブル（「このユーザーはこのジャンルをどれくらい好きか」を1行で表す）
- `RESTAURANTS.detail_json`はカラムを増やさずに、HotPepper APIから来た様々な追加情報（キャッチコピー・予算・営業時間・駐車場有無など）をJSON文字列としてそのまま1カラムに保存する設計。`Restaurant#detail`メソッドでHashに変換して取り出せる

## 🧭 主な画面とURL（`config/routes.rb`より）

| URL | 処理するアクション | 画面の内容 |
|---|---|---|
| `/` | `survey#home` | トップページ（このアプリの説明） |
| `/users/sign_in` 等 | Devise標準 | ログイン（ユーザーID・メールアドレスのどちらでも可）・新規登録・パスワード再設定（`/users/password/new` でメールを送り、メールのリンクから `/users/password/edit` で新しいパスワードを設定） |
| `/mypage` | `survey#mypage` | マイページ（おすすめ飲食店など） |
| `/form` | `survey#form` / `update_preferences` | 好みアンケートの入力・保存 |
| `/friends` | `survey#friends` | フレンド一覧・申請一覧 |
| `/relationships` | `relationships_controller` | フレンド申請の送信・承認・解除 |
| `/groups`, `/groups/:id` | `survey#groups` / `survey#group` | グループ一覧・作成、グループのおすすめ |
| `/search` | `survey#search` | 飲食店検索（HotPepper API利用） |
| `/restaurants/:id` | `survey#restaurant` | 飲食店詳細 |
| `/visit_histories`, `/visit_histories/:id` | `survey#visit_histories` / `visit_history` | 訪問履歴一覧・詳細 |
| `/users/:id` | `users_controller#show` | 他ユーザーの嗜好パラメータ閲覧（フレンドのみ） |

### 画面遷移図

```mermaid
flowchart TD
    subgraph 未ログイン
        TOP["トップ（使い方）<br>/"]
        SIGNUP["新規登録<br>/users/sign_up"]
        LOGIN["ログイン<br>/users/sign_in"]
        PWRESET["パスワード再設定<br>（メールを送る）<br>/users/password/new"]
        PWEDIT["新しいパスワードの設定<br>（メールのリンクから）<br>/users/password/edit"]
    end

    subgraph ログイン後
        FORM["好みアンケート<br>/form"]
        MYPAGE["マイページ<br>（個人のおすすめ）<br>/mypage"]
        SEARCH["飲食店の検索<br>/search"]
        SHOP["飲食店の詳細<br>/restaurants/:id"]
        VISITS["訪問履歴の一覧<br>/visit_histories"]
        VISIT["訪問履歴の詳細<br>（レビュー投稿）<br>/visit_histories/:id"]
        FRIENDS["フレンド<br>（申請・承認・解除）<br>/friends"]
        PROFILE["嗜好プロファイル<br>（自分・フレンド）<br>/users/:id"]
        GROUPS["グループ一覧・作成<br>/groups"]
        GROUP["グループのおすすめ<br>/groups/:id"]
    end

    TOP -->|新規登録| SIGNUP
    TOP -->|ログイン| LOGIN
    SIGNUP <--> LOGIN
    LOGIN -->|パスワードを忘れた方| PWRESET
    PWRESET -.->|メールのリンク| PWEDIT
    PWEDIT ==>|変更するとログイン| MYPAGE
    SIGNUP ==>|登録直後| FORM
    FORM ==>|はじめての回答を保存| MYPAGE
    LOGIN ==>|2回目以降| MYPAGE

    MYPAGE --> SEARCH
    MYPAGE --> FRIENDS
    MYPAGE --> GROUPS
    MYPAGE -->|食事嗜好| FORM
    MYPAGE --> VISITS
    MYPAGE -->|嗜好パラメータ| PROFILE
    MYPAGE -->|おすすめの店| SHOP
    MYPAGE -->|レビュー待ちの店| VISIT

    SEARCH --> SHOP
    SHOP -->|この店に行った| VISIT
    SHOP -->|← 検索結果へ| SEARCH
    VISIT -->|← 訪問履歴一覧| VISITS
    VISITS --> VISIT
    VISIT -->|店の情報| SHOP
    FRIENDS -->|フレンドの好み| PROFILE
    PROFILE -->|アンケートを編集| FORM
    PROFILE -->|フレンドリストへ戻る| FRIENDS
    GROUPS -->|作成・選択| GROUP
    GROUP -->|おすすめの店| SHOP
    GROUP -->|← グループ一覧| GROUPS
```

- 太い矢印（`==>`）は、ログイン・新規登録・パスワード変更の直後に自動で移動する流れ
- 点線の矢印（`-.->`）は、アプリの画面ではなくメールのリンクで移動する流れ
- 店の詳細の「← 検索結果へ」は、グループやマイページから来た場合も検索画面に戻る（[修正内容.md](修正内容.md) の課題）
- 全ページ共通のヘッダー：ロゴ（ログイン中はマイページ、ログイン前はトップへ）・使い方（トップへ）・マイページ・ログアウト（トップへ）
- 全ページ共通のフッター：HotPepperのクレジット
- 「← マイページ」「マイページへ戻る」の戻るリンクは省略している
- アカウント編集画面（`/users/edit`）は用意されているが、画面からのリンクは無い

### 画面の流れ

- **はじめての人**：トップ → 新規登録 → **アンケート**（全ジャンルの好みを回答）→ マイページ
  - おすすめにはアンケートの回答が必要なので、登録直後に必ずアンケートへ案内する（`Users::RegistrationsController#after_sign_up_path_for`）
- **2回目以降**：トップ → ログイン（ユーザーID または メールアドレス）→ マイページ
- ヘッダーは「ロゴ・使い方・マイページ・ログアウト」だけ（ログイン前は「ロゴ・ログイン」）。アンケート・検索・フレンド・グループ・訪問履歴へはマイページから入る
- **トップページ＝使い方のページ**：使い方（好みを答える → おすすめを見る → 行ったお店をレビュー）、グループでの使い方、そのほかの機能を載せている。新規登録・ログインのボタンはページ上部だけ。ログイン中はヘッダーの「使い方」から見られる
- 全ページの下部に、HotPepperの利用規約に従いクレジット（Powered by ホットペッパーグルメ Webサービス）を表示している

## 🍽️ おすすめの仕組み（発表用まとめ）

> 実装：`app/services/recommend_score.rb`　テスト：`test/services/recommend_score_group_test.rb`・`test/integration/review_flow_test.rb`

### 全体の流れ

アンケートで「最初の好み」を聞き、実際に行った店のレビューで「好みを少しずつ修正」していく。個人のおすすめにも、グループのおすすめにも、同じ修正が効く。

**役割分担**：「何を食べるか（ジャンル）」は**アプリが好みから選ぶ**。ユーザーが指定するのは「今日の状況」（エリア・人数・価格帯・営業時間帯・こだわり）だけ。

| | 飲食店の検索 | おすすめ（個人・グループ） |
|---|---|---|
| 目的 | **行きたい店・食べたい物が決まっている**ときに探す | **決まっていない**ときに、アプリに選んでもらう |
| 何を食べるか | ユーザーが決める（**キーワード**・ジャンル） | **アプリが好み（アンケート＋レビュー）から決める** |
| 今日の状況 | ユーザーが決める（エリア・人数・価格帯・営業時間帯・こだわり） | 同左 |

- **おすすめ画面にジャンル欄・キーワード欄を置かない理由**：置くと「何を食べるか」をユーザーが決めることになり、ただの検索と同じになる。推薦の効果（H1・H2・H4）も測れなくなる
- **検索画面にキーワード欄がある理由**：店名で特定の店を探す（例：行った店を見つけて「この店に行った」を記録し、レビューを書く）、料理名で探す（例：「寿司」）といった、**目的がはっきりしている**使い方のため。キーワードは「ジャンルよりさらに細かく、何を食べるか（どこに行くか）を決める」ものなので、おすすめには入れない
- **こだわり（飲み放題・個室・喫煙など）をアンケートで聞かない理由**：こだわりは「普段の好み」ではなく、**使う場面（昼か夜か、1人か大人数かなど）によって変わる**。アンケートで固定すると、昼に探しているのに飲み放題や喫煙できる店が優先されてしまう。そのため、その都度検索条件のこだわり欄で選んでもらう（一度アンケートに入れて試したが、この理由で取りやめた）

```mermaid
flowchart LR
    Q["① アンケート<br>17ジャンルを1〜5で回答"] --> M["② マッチ率<br>回答 × 20 %"]
    R["③ 行った店をレビュー<br>★1〜5"] --> A["レビュー補正<br>★5:+10 … ★1:−10"]
    A --> M
    M --> P["④ 個人のおすすめ<br>マッチ率が高いジャンルの店"]
    M --> G["⑤ グループのおすすめ<br>全員が満足しやすいジャンルの店"]
    P --> S["HotPepper APIで<br>指定エリアの店を検索"]
    G --> S
```

### ① アンケート → ② マッチ率

最初にジャンル（居酒屋・和食・ラーメン…の17種）ごとの好みを5段階で答えてもらい、**回答 × 20** をそのジャンルの「マッチ率」とする。

| 回答 | 5 大好き | 4 まあ好き | 3 どちらでもない | 2 あまり好きではない | 1 嫌い・アレルギー |
|---|---|---|---|---|---|
| マッチ率 | 100% | 80% | 60% | 40% | **対象外**（絶対におすすめしない） |

### ③ レビューで好みを修正する

「この店に行った」を記録した店に★を付けると、**その店のジャンル**のマッチ率が動く。

| レビューの★ | ★5 | ★4 | ★3 | ★2 | ★1 |
|---|---|---|---|---|---|
| マッチ率の補正 | **+10** | +5 | ±0 | −5 | **−10** |

- 同じジャンルのレビューは足し合わせる。ただし**上限は±20**（数回のレビューでアンケートの答えが極端にひっくり返らないようにするため）
- **アンケートの回答そのものは書き換えない**。補正はおすすめを出すたびにレビューから計算し直す（＝レビュー前後のマッチ率をあとから比較できる）
- 「嫌い・アレルギー（1）」と答えたジャンルは、★5を付けても候補に戻さない（アレルギーへの配慮）

**例**：居酒屋に「まあ好き（4）」と回答 → マッチ率80%

| その後のレビュー | 補正 | 居酒屋のマッチ率 |
|---|---|---|
| なし | 0 | 80% |
| ★5を1回 | +10 | 90% |
| ★5を3回 | +30 → 上限で **+20** | 100% |
| ★1を1回 | −10 | 70% |

### ④ 個人のおすすめ

1. マッチ率（レビュー補正込み）が **60%以上** のジャンルから、高い順に上位3ジャンルを選ぶ
2. 指定したエリア・人数・価格帯・営業時間帯・こだわり条件で、その3ジャンルの店をHotPepper APIで検索
3. マッチ率が高い順に最大12件表示（同じマッチ率の中はランダムにして、毎回同じ店ばかりにならないようにする）

→ ★5を付けたジャンルは上位に上がりやすく、★1を付けたジャンルは出にくくなる

### ⑤ グループのおすすめ

グループでは「平均的に好き」なだけでなく、**「誰か1人だけが我慢する」状況を避ける**ことを重視する。ジャンル c ごとに次の式でスコアを出し、高い順に上位3ジャンルの店を探す。

```
R(G, c) = メンバーのスコアの平均（A_c） − λ × メンバーのスコアのばらつき（標準偏差 σ_c）
λ = 0.5 と 0.9 ÷ √(人数−1) の小さい方（2〜4人は0.5、5人は0.45、6人は0.40、10人は0.30）
```

- **メンバーのスコア** ＝ レビュー補正込みのマッチ率 ÷ 20（1〜5段階に戻した値）
  - レビューが無ければアンケートの回答そのもの（4 → 4.0）。★5で +0.5、★1で −0.5
- **平均（A_c）が高い**ほど、みんなが好きなジャンル → スコアが上がる
- **ばらつき（σ_c）が大きい**ほど、好き嫌いが分かれるジャンル → スコアが下がる（2〜4人なら、ばらつき1.0につき0.5＝アンケート半段階分）
- **除外の仕組み**：1人でも「嫌い・アレルギー（1）」または未回答なら、そのジャンルは候補から外す
- **表示の順番**：スコアが高いジャンルの店から順に出す。スコアが（小数第2位まで）同じジャンルどうしは、店を1件ずつ交互に出す（例：居酒屋 (5,5,4,3)・イタリアン (3,4,5,5)・フレンチ (4,5,3,5) はどれも3.84で同点 → 居酒屋1件目 → イタリアン1件目 → フレンチ1件目 → 居酒屋2件目 …）。1つのジャンルを出し切ってから次を出すと、そのジャンルを好きな人だけが毎回優遇されるため。スコアの計算には影響しない

**例1**：AさんとBさんが、2人とも居酒屋に「まあ好き（4）」と回答したグループ

| 状況 | Aさん | Bさん | 平均 | ばらつき | スコア |
|---|---|---|---|---|---|
| レビューなし | 4.0 | 4.0 | 4.0 | 0 | 4.0 − 0 = **4.0** |
| 2人とも★5 | 4.5 | 4.5 | 4.5 | 0 | 4.5 − 0 = **4.5**（上がる） |
| Aさんだけ★5 | 4.5 | 4.0 | 4.25 | 0.25 | 4.25 − 0.125 = **4.125**（少し上がる） |
| Bさんだけ★1 | 4.0 | 3.5 | 3.75 | 0.25 | 3.75 − 0.125 = **3.625**（下がる） |
| Bさんがアレルギー（1） | 4.0 | 対象外 | — | — | **候補にしない** |

1人だけが★5を付けた場合は、好みの差が開いた分だけ控えめに上がる（全員が★5を付けたときほどは上がらない）。

**例2**：3人のグループで、平均とばらつきがどう効くか

| 3人の回答 | 平均 | ばらつき | スコア | 意味 |
|---|---|---|---|---|
| 5, 4, 4 | 4.33 | 0.47 | **4.10** | 全員が好き → 一番上 |
| 4, 4, 4 | 4.0 | 0 | **4.0** | 全員がまあ好き |
| 5, 5, 2 | 4.0 | 1.41 | **3.29** | 平均は同じでも、1人が我慢することになる → 下がる |
| 3, 3, 3 | 3.0 | 0 | **3.0** | 全員がどちらでもない |

> **式を変更した経緯**：最初は R(G,c) = A_c / (1 + σ_c) としていた。しかし、全員が「どちらでもない」（3,3,3 → 3.0）のジャンルが、全員が好き（5,4,4 → 2.95）のジャンルより上になってしまう問題が、デモ用のグループでの動作確認で見つかった。ばらつきの影響が強すぎたため、平均からばらつきの半分を差し引く形に変更した。

#### なぜ λ = 0.5 なのか、人数が多いと小さくするのはなぜか

λ は「意見が割れている分を、どれだけ減点するか」の強さ。次のルールを守れる範囲で決めた。

> **ルール：誰の好みも下がっていないなら、順位も下がらない**
> 例：(4, 4, 4) から1人だけ好みが上がった (5, 4, 4) は、(4, 4, 4) より上に来るべき

λ が大きすぎると、1人の好みが上がっただけで「意見が割れた」と見なされて減点され、順位が下がってしまう。人数2〜6人・各メンバーの点数2〜5（1は除外されるため）のすべての組み合わせで、このルールを守れる λ の上限を計算した。

| 人数 | λ の上限 | 本システムの λ |
|---|---|---|
| 2人 | 1.00 | 0.50 |
| 3人 | 0.71 | 0.50 |
| 4人 | 0.58 | 0.50 |
| 5人 | 0.50 | 0.45 |
| 6人 | 0.45 | 0.40 |

- 人数が増えるほど上限が小さくなる。1人の点数が1上がっても、平均は「1 ÷ 人数」しか増えないのに、ばらつきは大きく増えるため（上限はちょうど 1 ÷ √(人数−1)）
- λ を0.5のまま固定すると、5人で同点、6人では (5, 2, 2, 2, 2, 2) が (4, 2, 2, 2, 2, 2) より下になる逆転が起きた
- そこで λ = min(0.5, 0.9 ÷ √(人数−1)) とし、どの人数でも上限を下回るようにした。2〜8人のすべての組み合わせでルールが守られることを自動テスト（`test/services/recommend_score_group_test.rb`）で確認している
- 実験で使う2〜4人では λ = 0.5 のままなので、上の例1・例2の値は変わらない
- 0.5 そのものは「ばらつき1.0（4と2に割れる）でアンケート半段階分を引く」という分かりやすさで選んだ値。上限より下の範囲でどの値が一番納得されるかは、実験で確かめる

- グループのおすすめ画面を開くと、人数欄に**メンバー数が最初から入っている**（何も入力しなくても、全員が入れる店だけが出る。空にすれば人数指定なし）

### 現状の限界（今後の展望につながる点）

- レビューで使っているのは**総合の★だけ**。味・スピード・雰囲気の項目別の★やコメントは保存しているが、まだおすすめには使っていない
- 補正は**ジャンル単位**なので、「同じ居酒屋でもこの店は良かった、あの店はいまいち」という店ごとの違いは区別できない
- レビューが少ない新規ユーザーは、アンケートの回答だけで推薦される（コールドスタート問題）

## 🔎 飲食店検索の仕組みと課題

> 実装：`SurveyController#search_conditions`・`app/views/survey/_search_conditions.html.erb`・`HotpepperClient.search`・`Restaurant#matches_keyword?`
> テスト：`test/services/hotpepper_client_test.rb`・`test/services/recommend_score_user_test.rb`・`test/models/restaurant_test.rb`

### 3つの画面で共通の検索条件

「飲食店の検索」「個人のおすすめ（マイページ）」「グループのおすすめ」は、すべて同じ条件フォームを使う。検索画面だけ、店名・料理名の**キーワード欄**と**ジャンル欄**が追加される（おすすめでは、ジャンルはアプリが好みから選ぶため）。

| 条件 | 選び方 | 絞り方 |
|---|---|---|
| エリア | 入力（例：吉祥寺） | HotPepperのキーワード検索のあと、**住所かアクセス（最寄り駅など）にエリア名を含む店だけ**を残す（説明文に地名が出てくるだけの別の地域の店を除く。例：「吉祥寺」で目黒区の店が出ていた） |
| 人数 | 入力（例：10） | HotPepperの `party_capacity`（宴会で入れる最大人数）が**その人数以上**の店だけ |
| ジャンル（検索画面のみ） | 17種から**複数選択** | HotPepperのジャンルコード（ジャンルごとに問い合わせ） |
| 価格帯 | 1つ選ぶ | HotPepperの予算コード |
| 営業時間帯 | 1つ選ぶ（ランチ営業あり／23時以降も営業） | HotPepperのフラグ |
| こだわり | **複数選択**（個室・禁煙席・喫煙席・飲み放題・食べ放題） | 喫煙席以外はHotPepperの条件。**喫煙席あり**はAPIに条件が無いため、各店の禁煙情報（全面禁煙／一部禁煙／禁煙席なし）を見て「全面禁煙以外」をアプリ側で残す |

- **人数**：10人で探しているのに小さな店が出て結局店に電話して確認する、という負担を減らすため。結果の各店に「宴会 最大◯名」も表示する。グループのおすすめでは、メンバー数が最初から入る

### キーワード検索の絞り込み

- **課題**：HotPepperのキーワード検索は、店ページの説明文全体からあいまいに一致させるため、関係ない店が混ざる
  - 例：「うに」で検索すると「ぎゅう**にく**」「ぎゅう**にゅう**」を扱う店もヒットする（実際に試したところ10件中9件が無関係だった）
  - 料理名で正確に絞れるHotPepperの「料理マスタAPI」は提供が終了しているため、API側では解決できない
- **対処**：HotPepperから多めに（50件）取得したうえで、アプリ側で**店名・キャッチコピー・ジャンル名・ジャンルの説明・住所・アクセス**のどこかにキーワードを含む店だけを表示する（最大30件）
  - 全角／半角、大文字／小文字の違いは同じとみなす（「ＢＡＲ」と「bar」など）
  - 住所・アクセスも対象にしているので、「渋谷」「品川駅」などエリアでの検索もできる
  - **ひらがな2文字以下の短い語**（「うに」「すし」など）は、直前がひらがなの位置では一致させない。日本語は単語の区切りが無く、「ぎゅ**うに**く」「〜のよ**うに**」のように別の単語の途中に偶然含まれるため（「お」「ご」が付く「おすし」などは許す）
  - カタカナ→ひらがなの読み替えはしない（「ワギュウニク」が「うに」に一致してしまうため）
- **結果**：「うに」で50件取得 → 無関係な店を除いて約6件に（店名・キャッチコピーに「うに」「生うに」「うにく」などを含む店だけが残る）
- **残る限界**
  - 送り仮名の直後に続く書き方（「朝獲れうに」など）は、上の判定で除外されてしまう（本番データで試した範囲では該当は無かった）
  - カタカナとひらがなの書き分け（「スシ」と「すし」）は別の語として扱う
  - メニューにだけ書かれている料理名は、HotPepperのAPIから取れないため検索できない

## 🚀 本番環境とデプロイ

### 本番環境の構成

- **URL**: https://136-87-74-166.sslip.io
  - `sslip.io` は「IPアドレスをそのままドメイン名として使える」無料サービス。独自ドメインなしでHTTPS証明書を取得するために使っている
- **サーバー**: Google Compute Engine の VM `recommend-app`（`us-west1-b`、e2-micro、Ubuntu 24.04）
  - 外部IP `136.87.74.166` は静的IP（`recommend-app-ip`）として予約済み。VMを再起動してもIP（＝URL）は変わらない
  - メモリが1GBしかないため、2GBのスワップを作成している
- **イメージのビルド**: Cloud Build でビルドし、Artifact Registry（`us-west1-docker.pkg.dev/project-903d22fa-dae8-4728-980/recommend-app/app`）に保存
  - e2-micro上でビルドすると30分以上かかるため、ビルドはクラウド側で行い、VMは完成したイメージを取得して動かすだけにしている
- **VM上で動くコンテナ**（`deploy/compose.yml`）

```mermaid
flowchart LR
    U[ブラウザ] -- "HTTPS (443)" --> C["caddy<br>HTTPS終端・証明書自動更新"]
    U -- "HTTP (80)" --> C
    C -- "HTTPSへリダイレクト" --> U
    C -- "内部ネットワーク" --> A["app<br>Rails (Puma + Thruster)<br>Solid Queue同居"]
    A --> V[("Dockerボリューム app_storage<br>SQLite: production*.sqlite3")]
```

  - `caddy` … インターネットからの入口。Let's Encryptの証明書を自動取得・自動更新し、`app`へ中継する
  - `app` … Railsアプリ本体。外部にポートを公開しておらず、`caddy`経由でしかアクセスできない
  - DB（SQLite）はDockerボリューム `app_storage` に保存されるので、イメージを入れ替えても消えない

### 秘密情報の置き場所

| 値 | 置き場所 | 説明 |
|---|---|---|
| `RAILS_MASTER_KEY` | VMの `~/recommend_app/deploy/.env` | `config/master.key` の中身。credentials（HotPepper APIキー）の復号に使う |
| `SECRET_KEY_BASE` | 同上 | ログインCookie等の署名用。credentialsに入っていないため環境変数で渡している。**変えると全員ログアウトされるので変更しない** |
| `APP_DOMAIN` | 同上 | `136-87-74-166.sslip.io`。HTTPS証明書の取得と、受け付けるHostの制限に使う |

- `deploy/.env` はGitにもCloud Buildにも送られない（`.gitignore`・`.gcloudignore`で除外）。権限は所有者のみ読み書き可（600）
- 書式は `deploy/.env.example` を参照

### 初回セットアップで実行したこと（記録）

すべて手元PCの `gcloud` CLI から実行した。

1. **ファイアウォール**: 80/443番を開けるルールを作成（VMに付いている `http-server` / `https-server` タグが対象）
   ```
   gcloud compute firewall-rules create allow-http-https --network default --allow tcp:80,tcp:443 --target-tags http-server,https-server --source-ranges 0.0.0.0/0
   ```
2. **静的IP**: VMの外部IPを静的IPに昇格
   ```
   gcloud compute addresses create recommend-app-ip --addresses 136.87.74.166 --region us-west1
   ```
3. **Cloud Build / Artifact Registry**: APIを有効化し、イメージ置き場を作成
   ```
   gcloud services enable cloudbuild.googleapis.com artifactregistry.googleapis.com
   gcloud artifacts repositories create recommend-app --repository-format docker --location us-west1
   ```
4. **権限**: VM・Cloud Buildが使うサービスアカウント（`136645638671-compute@developer.gserviceaccount.com`）に、イメージ取得権限（`roles/artifactregistry.reader`）とビルド権限（`roles/cloudbuild.builds.builder`）を付与
5. **VMの準備**: SSHで入り、リポジトリを取得して初期設定スクリプトを実行
   ```
   gcloud compute ssh recommend-app --zone us-west1-b
   git clone -b recommend_app https://github.com/yusakutak/recommend_app.git ~/recommend_app
   cd ~/recommend_app
   bash deploy/setup_server.sh   # スワップ作成・Docker導入・Artifact Registry認証・毎日のDBバックアップ設定
   cp deploy/.env.example deploy/.env && nano deploy/.env   # 秘密情報を記入（SECRET_KEY_BASE は openssl rand -hex 64 で生成）
   chmod 600 deploy/.env
   ```
6. 下の「通常のデプロイ手順」で初回起動

### 通常のデプロイ手順（コードを更新したとき）

1. **手元PC**（リポジトリ直下）でイメージをビルド（3〜4分）
   ```
   gcloud builds submit --region us-west1 --tag us-west1-docker.pkg.dev/project-903d22fa-dae8-4728-980/recommend-app/app:latest .
   ```
   - 送信されるのは手元の作業ディレクトリの中身（コミット前の変更も含まれる）。デプロイ前にコミット・pushしておくこと
   - 今回は速度優先で `--machine-type e2-highcpu-8` を付けて実行した（1回数円〜十数円）。付けなければ無料枠（1日120分）の範囲で、少し時間がかかる
2. **VM上**で最新イメージを取得して入れ替え
   ```
   gcloud compute ssh recommend-app --zone us-west1-b
   cd ~/recommend_app && git pull
   docker compose -f deploy/compose.yml --env-file deploy/.env pull
   docker compose -f deploy/compose.yml --env-file deploy/.env up -d
   ```
   - コンテナ起動時に `db:prepare` が走るので、**マイグレーションは自動で適用される**
   - DBの列を消すなど元に戻せない変更を含むときは、先に `bash deploy/backup_db.sh` でバックアップを取っておく
3. **確認**: ブラウザで https://136-87-74-166.sslip.io を開く。おかしいときはログを見る
   ```
   docker compose -f deploy/compose.yml --env-file deploy/.env logs --tail 50 app
   ```

### バックアップ

- 毎日3時（UTC）に `deploy/backup_db.sh` がcronで実行され、VMの `~/backups/` にDBのコピーを保存する（14日分を保持、所有者のみ読める権限）
- 手動バックアップ: VM上で `bash ~/recommend_app/deploy/backup_db.sh`
- バックアップはVM内にしかないため、VM自体を削除すると一緒に消える点に注意

### メール送信とDBの確認（VM上で使う補助スクリプト）

VMに `gcloud compute ssh recommend-app --zone us-west1-b` で入り、`deploy/` のスクリプトをホームにコピーして使う（`cp ~/recommend_app/deploy/{set_smtp,users,prefs,db}.sh ~/`）。

| コマンド | 内容 |
|---|---|
| `bash ~/set_smtp.sh` | パスワード再設定メールの送信用Gmail（アプリ専用アカウント）とアプリパスワードを `deploy/.env` に保存し、再起動してテストメールを送る |
| `bash ~/users.sh` | 件数・ユーザーごとの回答数/レビュー数/所属グループ・グループ一覧・レビュー一覧を表示（読み取り専用） |
| `bash ~/prefs.sh` | アンケートの回答（ユーザー × ジャンルの好み）を表示（読み取り専用） |
| `bash ~/db.sh` | 本番DBを読み取り専用で開き、SQLを直接打つ（`.quit` で終了） |

手元のDB Browser for SQLiteで見る場合は、手元のPCで `gcloud compute scp recommend-app:/home/takei/backups/production-日付.sqlite3 . --zone us-west1-b` でバックアップを取得し、「読み取り専用で開く」で開く（個人情報を含むので、使い終わったら削除する）。

### デプロイ時に起きた問題と対処（記録）

| 症状 | 原因 | 対処 |
|---|---|---|
| VM上のビルドが30分以上終わらない | e2-microのCPUが非力で、本番に不要なテスト用gemまで入れていた | ビルドをCloud Buildに移し、`Dockerfile`の`BUNDLE_WITHOUT`を`development:test`に変更 |
| `Missing secret_key_base` で起動しない | credentialsに`secret_key_base`が入っていなかった | `SECRET_KEY_BASE`を生成して`deploy/.env`から環境変数で渡すようにした |
| 起動直後にアプリが落ちる（`Solid Queue has gone away`） | Solid QueueはDB接続を5本使うが、接続数の上限（`RAILS_MAX_THREADS`）が3だった | `RAILS_MAX_THREADS`を5に変更 |
| `setup_server.sh` が途中で止まる | crontabが空だと`crontab -l`が失敗し、`set -e`で終了していた | `\|\| true` で失敗しても続行するよう修正 |

## 🔒 セキュリティ対策と点検結果

### アプリで行っている対策

- **パスワード**: Deviseによりbcrypt（コスト12）でハッシュ化して保存。平文はどこにも保存されない
- **SQLインジェクション**: ユーザーの入力はすべてプレースホルダ（`?`）やハッシュ条件でActive Recordに渡しており、文字列連結でSQLを組み立てている箇所はない
- **XSS**: ERBの自動エスケープを使用。`html_safe`は固定文字列（矢印記号）にしか使っていない
- **他人のデータへのアクセス制限**: 訪問履歴・レビュー・グループは`current_user`経由でしか取得しない。他ユーザーの嗜好プロファイルはフレンドのみ閲覧可
- **フレンド申請の承認**: 申請を「受けた側」しか承認できない（以前は申請した側が自分で承認でき、勝手にフレンドになって相手の嗜好を見られる穴があったため修正。`test/integration/friend_request_security_test.rb`でテスト）
- **総当たり対策**: ログインは同一IPから3分間に10回、新規登録は1時間に10回まで（Rails 8の`rate_limit`）
- **メールアドレスの存在確認対策**: Deviseの`paranoid`モードで、パスワード再設定画面から「そのメールアドレスが登録済みか」が分からないようにしている
- **不要な個人情報を持たない**: 登録時の「名前」は使っていなかったため、入力欄とDBの列ごと削除した（表示はユーザーIDに統一）
- **入力値の検証**: アンケートの回答は1〜5、レビューの★は1〜5、コメントは200文字以内のみ保存
- **通信**: HTTPSのみ（HTTPはHTTPSへリダイレクト、HSTS有効）。`force_ssl`で安全なCookieのみ使用
- **Hostヘッダの制限**: `APP_DOMAIN`宛てのリクエストしか受け付けない（`config/environments/production.rb`）
- **ログ**: パスワード・メールアドレス・トークン等はログに出さない（`config/initializers/filter_parameter_logging.rb`）

### サーバーで行っている対策

- 外部に開いているポートは 22（SSH）・80・443 のみ。Railsのコンテナは外部に直接公開していない
- SSHは鍵認証のみ（パスワードログイン無効）
- OSのセキュリティ更新は `unattended-upgrades` で自動適用
- 秘密情報（`deploy/.env`）とDBバックアップは所有者のみ読める権限

### 点検結果（2026-12-02 実施）

| 点検項目 | 結果 |
|---|---|
| 静的解析（Brakeman 7.0.2） | SQLインジェクション・XSS等の警告 **0件**（Ruby 3.2のサポート終了の警告のみ） |
| 自動テスト | 16件すべて成功 |
| 秘密ファイルへの外部アクセス（`/.env`、`/deploy/.env`、`/.git/config`、`/config/master.key`、`/config/credentials.yml.enc`、`/storage/production.sqlite3`、`/log/production.log`、`/rails/info/routes` など） | すべて **404**（取得不可） |
| 未ログインで他人のページ（`/users/1` など） | ログイン画面へリダイレクト |
| アプリへの自動スキャン | `/.env`・`/.DS_Store`・`/graphql`・`/api/gql`などを狙うボットのアクセスは来ているが、すべて404でありデータは返していない |
| 不正なアカウント作成 | 本番DBのユーザーは本人の1件のみ |
| SSHへの不正ログインの試み | 約2日間（11/30〜12/2）で**約2,250回・421個のIPアドレス**から（`root`・`admin`・`debian`・`user`などで総当たり）。パスワードログインが無効なため **すべて失敗**（数え方は下の「SSHへの不正ログインの数え方」参照） |
| SSHのログイン成功履歴 | 本人のPCとGoogle CloudコンソールのブラウザSSHからのみ |

**結論: 点検時点で、不正アクセスやユーザー情報の流出は確認されず、問題はない。** インターネットに公開したサーバーには常にボットの自動スキャンが来るが、上記の対策ですべて弾けている。

### なぜ怪しいアクセスに404が返るのか（「検知」しているわけではない）

このアプリは、怪しいアクセスを見張って判定する仕組み（WAFや侵入検知システム）は**入れていない**。それでも秘密ファイルが取られないのは、「許可したものしか返さない」作りになっているから。「悪いものを見つけて止める」（ブラックリスト）のではなく、「決めたもの以外は存在しない扱い」（ホワイトリスト）になっている。

```mermaid
flowchart LR
    B["ボット<br>GET /.env"] --> C["caddy<br>（入口）"]
    C --> T["Rails（静的ファイル）<br>public/ に同名ファイルがあれば返す"]
    T -- "public/ に無い" --> R["Rails（ルーティング）<br>config/routes.rb に<br>定義されたURLか？"]
    R -- "定義されていない" --> N["404 Not Found"]
    R -- "定義されている" --> A["ログイン確認・<br>本人/フレンドか確認"]
```

1. **秘密ファイルはそもそも本番のイメージに入っていない**
   `config/master.key`・`deploy/.env`・`.git/`・`log/`・`storage/`（DB）は `.dockerignore` と `.gcloudignore` で除外しているので、Cloud Buildに送られず、本番のDockerイメージにも含まれない。中に無いものは取りようがない
2. **ファイルとして返すのは `public/` フォルダの中身だけ**
   中身はエラーページ（`404.html`など）・アイコン・`robots.txt`と、ビルド時に作られるCSS/JS（`public/assets`）だけで、公開して問題ないものしか置いていない。`config/` や `db/` のようなフォルダをURLで直接読む仕組みは無い
3. **それ以外のURLは `config/routes.rb` に書いたものしか受け付けない**
   `/.env` や `/wp-admin` のようなURLはどこにも定義されていないので、Railsが「そんなページは無い」と判断して404を返す。どんなURLが来ても、定義済みの画面以外には進めない
4. **定義済みのURLでも、ログインと権限を確認する**
   `/users/1` などはログインしていなければログイン画面へリダイレクト。ログインしていても、フレンドでなければ他人の嗜好は見られない
5. **DBは外から直接つながらない**
   SQLiteはアプリの中のファイルなので、MySQLのように外部から接続できるポートを持たない。Railsのコンテナもインターネットに直接公開しておらず、caddy経由でしか届かない

### SSHへの不正ログインの数え方

VM上でSSHのログ（systemdのjournal）を集計した。手順は以下。

```
gcloud compute ssh recommend-app --zone us-west1-b
sudo journalctl -u ssh --since "3 days ago" --no-pager > /tmp/ssh.log

grep -c 'Invalid user' /tmp/ssh.log                         # 存在しないユーザー名での試行 → 1,261回
grep -cE '(Connection closed|Disconnected) by authenticating user' /tmp/ssh.log
                                                             # root等の実在するユーザー名での試行 → 990回（うちroot 784回）
grep -c 'Failed password' /tmp/ssh.log                       # パスワードが試された回数 → 0回
grep -c 'Accepted' /tmp/ssh.log                              # ログイン成功 → 本人の操作のみ
grep -oE 'Invalid user [^ ]+' /tmp/ssh.log | awk '{print $3}' | sort | uniq -c | sort -rn | head
                                                             # 狙われたユーザー名ランキング（admin 379回、debian 114回…）
```

- 合計 **約2,250回**（1,261＋990）、攻撃元のIPアドレスは **421個**。VMを作った11/30から約2日間の数字
- `Failed password` が0回なのは、サーバーがパスワードによるログインを最初から受け付けていない（鍵認証のみ）ため。ボットは「鍵を持っていない」時点で門前払いされ、パスワードを試す段階にすら進めていない
- 成功したログイン（`Accepted`）は、接続元のIPアドレスとユーザー名を1件ずつ確認し、本人のPC（gcloud）とGoogle CloudコンソールのブラウザSSHからのものだけだと確かめた
- これは特定の誰かに狙われているわけではなく、インターネット上の全IPアドレスを片っ端から試すボットによるもの。公開サーバーならどこでも起きる
- ※最初の点検では「約4,000件」と記録したが、これは1回の試行で複数行出るログの**行数**を数えていたため。試行回数として数え直したのが上の数字

アプリ側の不審なアクセスは、Railsのリクエストログ（`docker compose ... logs app`）から、URL・応答コード・接続元IPを集計して確認した。`/.env` や `/config/master.key` のような怪しいURLに200（成功）を返したものが**1件も無い**ことを確かめている。

### なぜ今はCloudflareを使わなくて大丈夫なのか

Cloudflareは主に「大量アクセス（DDoS）からサーバーを守る」「怪しいリクエストを手前で止める（WAF）」「サーバーのIPアドレスを隠す」ためのサービス。現状これらが無くても困らない理由は以下。

| Cloudflareが守ってくれること | 今の状態 |
|---|---|
| 怪しいURL・攻撃パターンを手前で止める（WAF） | 上の「なぜ404が返るのか」のとおり、そもそもアプリ側に取られて困る入口が無い。SQLインジェクション・XSSも静的解析で0件 |
| パスワード総当たりを止める | ログイン・登録にRails側で回数制限を入れ済み |
| DDoS（大量アクセスでサーバーを落とす攻撃）を防ぐ | 防げない。ただ、卒論・ゼミ用の小規模アプリが狙われる可能性は低く、落ちてもデータは消えず、再起動すれば戻る。DDoSで一番の実害になりやすい「通信料金の急増」は、GCPの予算アラートを設定済みなのでメールで気づける（※GCPの予算は通知のみで、自動で課金を止めるものではない） |
| サーバーのIPアドレスを隠す | 隠せていない。ただ、IPを知られても上記の対策で中には入れない |
| HTTPS化 | Caddy＋Let's Encryptで対応済み |

逆に、今Cloudflareを入れるには次の手間とコストがかかる。

- **独自ドメインが必要**（年1,000〜2,000円程度）。今の `sslip.io` のURLではCloudflareを間に挟めない
- IPアドレスはすでにボットに知られているので、効果を出すには「Cloudflare経由以外のアクセスをファイアウォールで遮断する」設定まで必要
- HTTPS証明書の取り方（Caddyの設定）も変更が必要

**導入を考えるタイミング**: 独自ドメインで一般公開して知らない人が使い始めたとき、実際にアクセス集中でサーバーが落ちるようになったとき、ボットによる大量登録などの被害が出たとき。

### 今後の課題

- **Rubyのバージョンアップ**: Ruby 3.2は2026年3月でサポートが終了しており、セキュリティ修正が出なくなっている。3.3以降への更新が望ましい
- **独自ドメインとCloudflare**: 一般公開して利用者が増える場合は、独自ドメインを取得してCloudflare（無料プラン）経由にすると、DDoS対策やサーバーIPの秘匿ができる
- **バックアップの外部保存**: 現在バックアップはVM内のみ。Cloud Storageなど別の場所にも保存するとより安全
- **メール送信**: アプリ専用のGmail経由で送信している。Gmailの送信上限（1日500通程度）を超える規模になったら、SendGrid等の送信サービスに切り替える

---

This README would normally document whatever steps are necessary to get the
application up and running.

Things you may want to cover:

* Ruby version

* System dependencies

* Configuration

* Database creation

* Database initialization

* How to run the test suite

* Services (job queues, cache servers, search engines, etc.)

* Deployment instructions

* ...

-deviseの説明-
Depending on your application's configuration some manual setup may be required:

  1. Ensure you have defined default url options in your environments files. Here
     is an example of default_url_options appropriate for a development environment
     in config/environments/development.rb:

       config.action_mailer.default_url_options = { host: 'localhost', port: 3000 }

     In production, :host should be set to the actual host of your application.

     * Required for all applications. *

  2. Ensure you have defined root_url to *something* in your config/routes.rb.
     For example:

       root to: "home#index"

     * Not required for API-only Applications *

  3. Ensure you have flash messages in app/views/layouts/application.html.erb.
     For example:

       <p class="notice"><%= notice %></p>
       <p class="alert"><%= alert %></p>

     * Not required for API-only Applications *

  4. You can copy Devise views (for customization) to your app by running:

       rails g devise:views

     * Not required *
# Todoリスト
① ER図を完成させる
② モデルの関連をRailsコードで書いてみる
③ migrationをまとめて作成する
④ ワイヤーフレームを作る
⑤ route設計
⑥ Devise導入（認証）
⑦ 主要CRUDを作って動かす

# 内容
概要
現代社会において、友人やグループでの飲食店選定は、個人の嗜好の多様性や情報過多により、しばしば非効率的なプロセスとなっている。本研究で提案する「今日の食事決め太郎」は、この課題を解決するためのパーソナライズされたソーシャル型飲食店推薦ウェブアプリケーションである。
本システムは、ユーザのレビューフィードバックに基づく学習型レコメンドエンジンを中核とし、料理ジャンル、予算、移動距離、雰囲気といった嗜好パラメータを動的に更新・可視化する。さらに、フレンドの嗜好パラメータ相互閲覧機能や、候補店舗を共有できるグループチャット機能といったソーシャル要素を統合することで、集団意思決定プロセスを支援する。
これにより、利用者は個人の好みに最適化されたレコメンドを受け取るとともに、他者の好みを考慮した効率的かつ合意形成が容易な食事場所決定を実現する。本アプリケーションは、従来の検索ベースのプラットフォームに対し、パーソナライゼーションとソーシャルコラボレーションの側面で優位性を示す。

機能
・ユーザ登録並びにdeviseを用いた認証機能(名前・ID・Email登録)
・ログイン/ログアウト機能
・フレンド登録/削除機能
・飲食店検索機能(飲食店はHotpepperAPIを利用)
・グループ作成/参加機能(フレンドをグループへ招待、グループへ参加可能)
・グループ内チャット機能(LINEのようなトークルームをイメージ)
・レコメンドによって訪れた飲食店に対するレビュー機能
・食事/属性嗜好アンケート機能(食事の好き嫌いの5段階評価＋
飲食店の価格帯・サービス内容の好みのチェックボックス形式のアンケート)
・訪れた飲食店の履歴確認機能(過去に自分やフレンドがその店につけた評価の確認やお店の概要、位置をマップ上で確認可能)
・マイページ上での個人向け飲食店推薦機能(アンケート機能によるユーザ地震に対する飲食店の表示)
・フィードバック機能(ユーザが本アプリを利用した際の意見を入力する機能)
・各ユーザの嗜好パラメータ確認機能(アンケート機能の嗜好情報がベース)
・レビュー後のユーザ嗜好情報の自動調整

##APIの情報取得に必要なコマンド
#ジャンルの種類取得
rails runner "require 'net/http'; require 'json'; api_key = Rails.application.credentials.dig(:hotpepper, :api_key); uri = URI('https://webservice.recruit.co.jp/hotpepper/genre/v1/'); uri.query = URI.encode_www_form(key: api_key, format: 'json'); res = Net::HTTP.get_response(uri); body = JSON.parse(res.body); puts body.inspect"

#価格取得に必要なコマンド
rails runner "require 'net/http'; require 'json'; api_key = Rails.application.credentials.dig(:hotpepper, :api_key); uri = URI('https://webservice.recruit.co.jp/hotpepper/budget/v1/'); uri.query = URI.encode_www_form(key: api_key, format: 'json'); res = Net::HTTP.get_response(uri); body = JSON.parse(res.body); puts body.inspect"

#各お店の詳細情報取得に必要なコマンド
rails runner "require 'net/http'; require 'json'; api_key = Rails.application.credentials.dig(:hotpepper, :api_key); uri = URI('https://webservice.recruit.co.jp/hotpepper/gourmet/v1/'); uri.query = URI.encode_www_form(key: api_key, keyword: '地名“例：吉祥寺”', count: 1, format: 'json'); res = Net::HTTP.get_response(uri); body = JSON.parse(res.body); shop = body.dig('results','shop')&.first; shop.each { |k,v| puts \"#{k}: #{v.inspect[0,150]}\" }"


#　中間発表フィードバック
・価格帯の絞り込み→APIあるから実装可能◎
・皆の間をとるのもいいが、一人がここ行きたいってところに行くことも多い
→使う場面の明確化　→発表に向けて定義づけ必要◎

・店の雰囲気をレコメンドの参照にするべき　→食べログAPIのコストかかるから△
・検索ボタンの位置が分かりにくい→修正可能◎
・場所決めのオプション→google place apiコストかかるから△
・リアルタイムの空き状況→そのお店が公開しているかによるしAPIでは閲覧できない✖
・個人向けにもレコメンドしてほしい
→ユーザへのおすすめにユーザベース協調フィルタリング導入？(コサイン類似度によるコーディング)https://leisurelab.hatenablog.com/entry/user-based-cf△

#　進捗報告フィードバック
・アレルギー・宗教上の理由で食べれないのはどうする？
→嫌いだけでいいのではないか？；各理由に関しては飲食店がある程度絞れた時点で各自決めてもらえばいいのでは？
→APIの機能にないから難しい
・クラウドフレア　無料枠あり　サーバー立ち上げる必要あり

スマホ画面用に修正
・検索機能を上に持ってくる、ヘッダーの修正
・ラジオボタンをチェックボックスに変更
・ジャンルの部分が縦長すぎるから閉じれるようにしたい

