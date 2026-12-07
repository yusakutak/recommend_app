/**
 * 卒業研究「今日の食事決めたろう」評価アンケート（事前・事後）を Google フォームとして自動作成する
 *
 * 使い方:
 *   1. https://script.google.com を開き「新しいプロジェクト」
 *   2. 最初からあるコードを全部消して、このファイルの中身を貼り付けて保存
 *   3. 上の関数選択で createAllForms を選び「実行」→ Googleアカウントの権限を許可
 *   4. 「実行ログ」に事前・事後フォームの「回答用URL」「編集用URL」「集計シートURL」が出る
 *   5. Googleドライブに2つのフォームと、回答が自動で入るスプレッドシートが作られる
 *      （フォームが「未公開」になっていたら、編集画面右上の「公開」を押す）
 */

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

// System Usability Scale（SUS）日本語版。奇数番は肯定、偶数番は否定の文言
const SUS_ITEMS = [
  'このアプリをしばしば使いたいと思う',
  'このアプリは不必要なほど複雑だと感じた',
  'このアプリは容易に使いこなせると思った',
  'このアプリを使うには、詳しい人のサポートが必要だと感じた',
  'このアプリのさまざまな機能はよくまとまっていると感じた',
  'このアプリには一貫性のないところが多いと感じた',
  'たいていの人は、このアプリの使い方をすぐに覚えられると思う',
  'このアプリはとても扱いにくいと感じた',
  'このアプリを使うことに自信があると感じた',
  'このアプリを使い始める前に、多くのことを覚える必要があった',
];

function createAllForms() {
  const pre = createPreForm_();
  const post = createPostForm_();
  [['事前', pre], ['事後', post]].forEach(([label, r]) => {
    Logger.log('【%s】回答用URL: %s', label, r.form.getPublishedUrl());
    Logger.log('【%s】編集用URL: %s', label, r.form.getEditUrl());
    Logger.log('【%s】集計シートURL: %s', label, r.sheet.getUrl());
  });
}

// ---------------------------------------------------------------- 事前アンケート
function createPreForm_() {
  const form = FormApp.create('【事前】食事の店決めに関するアンケート');
  form.setDescription(
    '卒業研究「飲食店推薦アプリ」の効果を検証するためのアンケートです。\n' +
    'アプリでアカウント登録と、アプリ内の「好みのアンケート」（17ジャンル）が終わったら、' +
    'マイページでエリアを入力しておすすめを表示する前にご回答ください。（所要時間：約5分）'
  );
  form.setProgressBar(true);
  form.setConfirmationMessage(
    'ご回答ありがとうございました。このあとアプリをご利用ください。\n' +
    '※利用期間中は、アプリ内の好みのアンケートを答え直さないでください（研究の分析に使うため）。\n' +
    '※パスワードを忘れた場合は、ログイン画面の「Forgot your password?」から再設定できます。'
  );

  addConsent_(form);

  form.addPageBreakItem().setTitle('あなたについて');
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

// ---------------------------------------------------------------- 事後アンケート
function createPostForm_() {
  const form = FormApp.create('【事後】飲食店推薦アプリの利用に関するアンケート');
  form.setDescription(
    '卒業研究「飲食店推薦アプリ」の効果を検証するためのアンケートです。\n' +
    '利用期間の終了後にご回答ください。（所要時間：約10分）'
  );
  form.setProgressBar(true);
  form.setConfirmationMessage('ご回答ありがとうございました。ご協力に感謝します。');

  addConsent_(form);

  form.addPageBreakItem().setTitle('利用状況');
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

  const susPage = form.addPageBreakItem().setTitle('アプリ全体の使いやすさ');
  addLikertGrid_(form, 'あてはまるものを選んでください', SUS_ITEMS);
  addLikertGrid_(form, '今後の利用について', [
    '今後もこのアプリを使いたい',
    '友人にこのアプリを勧めたい',
  ]);

  groupUsed.setChoices([
    groupUsed.createChoice('使った', groupPage),
    groupUsed.createChoice('使っていない', susPage),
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
function addConsent_(form) {
  form.addSectionHeaderItem().setTitle('研究へのご協力のお願い').setHelpText(
    '・このアンケートは卒業研究の評価のみに使用します。\n' +
    '・回答は任意です。途中でやめても不利益はありません。\n' +
    '・事前・事後の回答をひも付けるため、アプリのユーザーIDをお聞きします。' +
    'メールアドレスは収集しません。\n' +
    '・論文では統計的に処理した結果と、個人が特定できない形に加工した自由記述のみを掲載します。\n' +
    '・回答後でも、研究者に申し出れば回答を削除できます。'
  );
  form.addCheckboxItem().setTitle('上記に同意しますか？')
    .setChoiceValues(['同意して回答する']).setRequired(true);
}

function addRespondentCode_(form) {
  const validation = FormApp.createTextValidation()
    .requireTextMatchesPattern('^[A-Za-z0-9_]{4,20}$')
    .setHelpText('半角英数字と_（4〜20文字）で、@を付けずに入力してください')
    .build();
  form.addTextItem()
    .setTitle('アプリのユーザーID')
    .setHelpText('事前・事後アンケートと利用記録をひも付けるためだけに使います（@は不要）')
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
