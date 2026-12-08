/**
 * 卒業研究「今日の食事決めたろう」の実験用 Google フォームを3つ自動作成する
 *   ① 研究協力の同意フォーム（アプリに登録する前に回答）
 *   ② 事前アンケート（登録・好みのアンケートの後、おすすめを使う前に回答）
 *   ③ 事後アンケート（利用期間の終了後に回答）
 * ※ 同意はアプリでは取らず、①のフォームで取る。アプリは登録した時点から記録を取るため、①を一番最初にする
 *
 * 使い方:
 *   1. https://script.google.com を開き「新しいプロジェクト」
 *   2. 最初からあるコードを全部消して、このファイルの中身を貼り付けて保存
 *   3. 上の関数選択で createAllForms を選び「実行」→ Googleアカウントの権限を許可
 *   4. 「実行ログ」に3つのフォームの「回答用URL」「編集用URL」「集計シートURL」が出る
 *   5. 参加者には ① の回答用URLだけを送ればよい（① の回答後の画面に、アプリと ② のURLが出る）
 *      ③ の回答用URLは、利用期間の終わりに送る
 *      （フォームが「未公開」になっていたら、編集画面右上の「公開」を押す）
 */

// アプリのURL（同意フォームの回答後に案内する）
const APP_URL = 'https://136-87-74-166.sslip.io';

// 5段階リッカート尺度（全設問で共通にして、事前・事後を同じ物差しで比べられるようにする）
const SCALE5 = [
  '1 全くそう思わない',
  '2 あまりそう思わない',
  '3 どちらともいえない',
  '4 ややそう思う',
  '5 とてもそう思う',
];

const TIME_CHOICES = ['5分未満', '5〜10分', '10〜20分', '20〜30分', '30分以上'];

// 事前・事後で「まったく同じ文言」で聞く設問（変化を比較するため）
// ※ 1・2番目は「そう思う」ほど悪い（逆転項目）。分析時は項目ごとに比較する
const INDIVIDUAL_ITEMS = [
  '店を決めるのに時間がかかる',
  '店を選ぶのが面倒・負担に感じる',
  '自分の好みに合った店を見つけやすい',
  '選んだ店に満足することが多い',
  '行ったことのない新しい店に出会える',
];

// ※ 1〜4番目は逆転項目
const GROUP_ITEMS = [
  'グループで店を決めるのに時間がかかる',
  'メンバーそれぞれの好みを把握するのが難しい',
  '自分の希望を言い出しにくい',
  '決まった店に不満を持つメンバーがいることがある',
  '全員が納得できる店に決まることが多い',
];

function createAllForms() {
  const pre = createPreForm_();
  const post = createPostForm_();
  // 同意フォームの回答後の画面に事前アンケートのURLを出すため、最後に作る
  const consent = createConsentForm_(pre.form.getPublishedUrl());
  [['① 同意', consent], ['② 事前', pre], ['③ 事後', post]].forEach(([label, r]) => {
    Logger.log('【%s】回答用URL: %s', label, r.form.getPublishedUrl());
    Logger.log('【%s】編集用URL: %s', label, r.form.getEditUrl());
    Logger.log('【%s】集計シートURL: %s', label, r.sheet.getUrl());
  });
}

// ---------------------------------------------------------------- ① 研究協力の同意フォーム
function createConsentForm_(preUrl) {
  const form = FormApp.create('【最初に】研究へのご協力のお願い（同意フォーム）');
  form.setDescription(
    '中央大学 国際情報学部の卒業研究「グループベースの飲食店推薦システム“今日の食事決めたろう”の開発と効用検証」への' +
    'ご協力のお願いです。アプリに登録する前に、以下をお読みのうえ、同意いただける場合はご回答ください。（所要時間：約1分）'
  );
  form.setConfirmationMessage(
    'ご協力ありがとうございます。次の順番で進めてください。\n' +
    '1. アプリ（' + APP_URL + '）で、いま入力したユーザーIDで新規登録する\n' +
    '2. 登録の直後に出る「好みのアンケート」（17ジャンル）に答える\n' +
    '3. おすすめを表示する前に、事前アンケートに答える：' + preUrl + '\n' +
    '4. その後1〜2週間、お店選びにアプリを使う（最後に事後アンケートをお送りします）'
  );

  form.addSectionHeaderItem().setTitle('研究の内容と、記録する情報について').setHelpText(
    '・研究の目的：グループで食事に行くとき、メンバー全員の好みを考えたお店選びをアプリで手助けできるかを調べます。\n' +
    '・お願いすること：アプリへの登録と好みのアンケート、事前・事後アンケート（各5〜10分）、' +
    '約1〜2週間、普段のお店選びにアプリを使うこと（行ったお店のレビュー、グループでのお店選びなど）。\n' +
    '・記録する情報：アプリのユーザーIDとメールアドレス（ログインとパスワード再設定のため）、好みのアンケートの回答、' +
    '行ったお店とレビュー、フレンド・グループ、ログインの回数と日時、アプリを使った日、事前・事後アンケートの回答。' +
    '氏名・位置情報は記録しません。パスワードは元に戻せない形で保存するため、研究者を含め誰も見ることはできません。\n' +
    '・使い道：卒業研究（論文・学会発表）のためだけに使い、研究者以外に渡しません。' +
    '論文には、統計的に処理した結果と、個人が特定できない形に加工した感想のみを載せます。\n' +
    '・削除：研究が終わったら（卒業論文の提出・発表後）、記録した情報は削除します。\n' +
    '・安全対策：通信は暗号化し、ログインの試行回数も制限しています。リスクは低く抑えていますが、ゼロにはできません。' +
    '念のため、他のサービスと同じパスワードは使わないでください。\n' +
    '・参加は自由です。参加しなくても、途中でやめても不利益はありません。' +
    '参加した後でも、研究者に連絡すれば同意を取り消して、データを削除できます。\n' +
    '・アプリの利用は無料ですが、実際にお店で飲食した代金はご自身の負担となります。\n' +
    '・問い合わせ先：竹井 佑朔（中央大学 国際情報学部 国際情報学科）a23.ke5t@g.chuo-u.ac.jp　指導教員：飯尾 淳'
  );
  form.addCheckboxItem().setTitle('上記の内容を読み、研究への協力に同意しますか？')
    .setChoiceValues(['同意する']).setRequired(true);
  addRespondentCode_(form, 'これからアプリで登録するユーザーID',
    '半角英数字と_（4〜20文字）。このIDでアプリに登録してください。事前・事後アンケートと利用記録をひも付けるために使います');

  return { form: form, sheet: linkSheet_(form, '【同意】研究協力の同意（回答）') };
}

// ---------------------------------------------------------------- ② 事前アンケート
function createPreForm_() {
  const form = FormApp.create('【事前】食事の店決めに関するアンケート');
  form.setDescription(
    '卒業研究「飲食店推薦アプリ」の効果を検証するためのアンケートです。同意フォームに回答した方が対象です。\n' +
    'アプリでアカウント登録と、アプリ内の「好みのアンケート」（17ジャンル）が終わったら、' +
    'マイページでエリアを入力しておすすめを表示する前にご回答ください。（所要時間：約5分）'
  );
  form.setProgressBar(true);
  form.setConfirmationMessage(
    'ご回答ありがとうございました。このあとアプリをご利用ください。\n' +
    '※利用期間中は、アプリ内の好みのアンケートを答え直さないでください（研究の分析に使うため）。\n' +
    '※パスワードを忘れた場合は、ログイン画面の「Forgot your password?」から再設定できます。'
  );

  form.addSectionHeaderItem().setTitle('あなたについて');
  addRespondentCode_(form);
  form.addMultipleChoiceItem().setTitle('年代')
    .setChoiceValues(['10代', '20代', '30代', '40代以上']).setRequired(true);
  form.addMultipleChoiceItem().setTitle('外食の頻度')
    .setChoiceValues(['週3回以上', '週1〜2回', '月2〜3回', '月1回以下']).setRequired(true);
  form.addCheckboxItem().setTitle('ふだん店探しに使うもの（複数選択可）')
    .setChoiceValues(['食べログ', 'ホットペッパーグルメ', 'Googleマップ', 'Instagram・TikTokなどのSNS', '友人・家族に聞く', '特に調べない'])
    .showOtherOption(true).setRequired(true);

  form.addPageBreakItem().setTitle('自分で店を決めるとき')
    .setHelpText('ふだん、外食する店を自分で決めるときについてお答えください。');
  addLikertGrid_(form, 'あてはまるものを選んでください', INDIVIDUAL_ITEMS);
  addTimeQuestion_(form, '自分で店を決めるとき、決まるまでにかかる時間はどのくらいですか');

  form.addPageBreakItem().setTitle('友人などグループで店を決めるとき')
    .setHelpText('ふだん、2人以上で外食する店を決めるときについてお答えください。');
  addLikertGrid_(form, 'あてはまるものを選んでください', GROUP_ITEMS);
  addTimeQuestion_(form, 'グループで店を決めるとき、決まるまでにかかる時間はどのくらいですか');

  form.addPageBreakItem().setTitle('自由記述');
  form.addParagraphTextItem()
    .setTitle('店を決めるときに困っていること・不満に感じていることを自由に書いてください');
  form.addParagraphTextItem()
    .setTitle('店を選ぶときに重視していること（味・値段・雰囲気・提供の速さなど）を教えてください');

  return { form: form, sheet: linkSheet_(form, '【事前】店決めアンケート（回答）') };
}

// ---------------------------------------------------------------- ③ 事後アンケート
function createPostForm_() {
  const form = FormApp.create('【事後】飲食店推薦アプリの利用に関するアンケート');
  form.setDescription(
    '卒業研究「飲食店推薦アプリ」の効果を検証するためのアンケートです。同意フォームに回答した方が対象です。\n' +
    '利用期間の終了後にご回答ください。（所要時間：約10分）'
  );
  form.setProgressBar(true);
  form.setConfirmationMessage('ご回答ありがとうございました。ご協力に感謝します。');

  form.addSectionHeaderItem().setTitle('利用状況');
  addRespondentCode_(form);
  form.addMultipleChoiceItem().setTitle('利用期間中に、このアプリで店を探した回数')
    .setChoiceValues(['1〜2回', '3〜5回', '6〜10回', '11回以上']).setRequired(true);
  form.addCheckboxItem().setTitle('使った機能（複数選択可）')
    .setChoiceValues([
      '個人のおすすめ（マイページ）',
      'グループのおすすめ',
      '飲食店の検索（キーワード・ジャンル）',
      'フレンド機能',
      '嗜好プロファイル（自分・フレンドの好み）',
      'お店の訪問記録（この店に行った）・レビュー',
      'アプリの説明ページ（使い方）',
    ])
    .setRequired(true);

  form.addPageBreakItem().setTitle('このアプリで自分の店を決めたとき');
  addLikertGrid_(form, 'あてはまるものを選んでください', INDIVIDUAL_ITEMS);
  addTimeQuestion_(form, 'このアプリで店を決めたとき、決まるまでにかかった時間はどのくらいですか');
  addLikertGrid_(form, 'おすすめ機能について、あてはまるものを選んでください', [
    'おすすめされた店は自分の好みに合っていた',
    'マッチ率の表示は店を選ぶ参考になった',
    'なぜその店がおすすめされたのか理解できた',
    // このアプリの中心の考え方（何を食べるかはアプリが選び、ユーザーは状況だけ指定する）の評価。H1の裏付け
    '何を食べるか自分で決めなくても、店を選ぶことができた',
  ]);
  form.addScaleItem()
    .setTitle('レビューを書いた後、おすすめが自分の好みにより近づいたと感じた')
    .setHelpText('レビューを書いていない場合は空欄のままにしてください')
    .setBounds(1, 5).setLabels('全くそう思わない', 'とてもそう思う');
  // 選択肢の行き先は、後ろのページを作ってから設定する
  const groupUsed = form.addMultipleChoiceItem()
    .setTitle('グループのおすすめ機能を使いましたか？').setRequired(true);

  const groupPage = form.addPageBreakItem().setTitle('このアプリでグループの店を決めたとき');
  addLikertGrid_(form, 'あてはまるものを選んでください',
    GROUP_ITEMS.concat([
      'グループのおすすめは、メンバー全員の好みを考慮していると感じた',
      // 人数にメンバー数が自動で入り、全員が入れる店だけを表示する機能の評価
      'メンバー全員が入れる広さの店が表示された',
    ]));
  addTimeQuestion_(form, 'このアプリでグループの店を決めたとき、決まるまでにかかった時間はどのくらいですか');

  const usePage = form.addPageBreakItem().setTitle('アプリ全体について');
  addLikertGrid_(form, '今後の利用について', [
    '今後もこのアプリを使いたい',
    '友人にこのアプリを勧めたい',
  ]);

  groupUsed.setChoices([
    groupUsed.createChoice('使った', groupPage),
    groupUsed.createChoice('使っていない', usePage),
  ]);

  form.addPageBreakItem().setTitle('自由記述');
  form.addParagraphTextItem().setTitle('このアプリで良かった点を教えてください');
  form.addParagraphTextItem().setTitle('使いにくかった点・改善してほしい点を教えてください');
  form.addParagraphTextItem()
    .setTitle('おすすめされた店が好みに合わなかったことがあれば、具体的に教えてください（どんな店で、なぜ合わなかったか）');
  form.addParagraphTextItem()
    .setTitle('「味・スピード・雰囲気」以外に、店選びやレビューで重視したい観点があれば教えてください');

  return { form: form, sheet: linkSheet_(form, '【事後】アプリ利用アンケート（回答）') };
}

// ---------------------------------------------------------------- 共通部品
function addRespondentCode_(form, title, help) {
  const validation = FormApp.createTextValidation()
    .requireTextMatchesPattern('^[A-Za-z0-9_]{4,20}$')
    .setHelpText('半角英数字と_（4〜20文字）で、@を付けずに入力してください')
    .build();
  form.addTextItem()
    .setTitle(title || 'アプリのユーザーID')
    .setHelpText(help || '同意フォーム・事前・事後アンケートと利用記録をひも付けるためだけに使います（@は不要）')
    .setValidation(validation)
    .setRequired(true);
}

function addLikertGrid_(form, title, rows) {
  return form.addGridItem().setTitle(title).setRows(rows).setColumns(SCALE5).setRequired(true);
}

function addTimeQuestion_(form, title) {
  return form.addMultipleChoiceItem().setTitle(title).setChoiceValues(TIME_CHOICES).setRequired(true);
}

// 回答が自動で書き込まれるスプレッドシートを作ってフォームにつなぐ
function linkSheet_(form, name) {
  const sheet = SpreadsheetApp.create(name);
  form.setDestination(FormApp.DestinationType.SPREADSHEET, sheet.getId());
  return sheet;
}
