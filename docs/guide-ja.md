# Boreal ユーザガイド

[English](guide.md) | [Deutsch](guide-de.md) | [Español](guide-es.md) | [Français](guide-fr.md) | [Italiano](guide-it.md) | [Polski](guide-pl.md) | [Português](guide-pt.md) | [Türkçe](guide-tr.md)<br>
[Русский](guide-ru.md) | [Українська](guide-uk.md) | [Հայերեն](guide-hy.md) | [हिन्दी](guide-hi.md) | [简体中文](guide-zh-Hans.md) | [繁體中文](guide-zh-Hant.md) | <strong>日本語</strong> | [한국어](guide-ko.md)

## モニタリングを始める

1. [最新リリース](https://github.com/NeverStock/Boreal/releases/latest)から DMG と対応する SHA-256 ファイルをダウンロードし、開く前に[ディスクイメージを検証](../SECURITY.md)してください。このテスト版には Developer ID 署名がなく、Apple の公証も受けていません。Gatekeeper は有効のままにしてください。配布元を信頼できない場合、チェックサムが一致しない場合、または macOS がマルウェアや破損を警告した場合は、作業を中止してください。

   Boreal 2.30 の両方のファイルを「ダウンロード」に保存します。「ターミナル」で次のコマンドを実行し、結果を確認します。正常な場合は `Boreal-2.30.dmg: OK` と表示されます。

   ```sh
   cd ~/Downloads && shasum -a 256 -c Boreal-2.30.dmg.sha256
   ```

2. macOS 13 以降で DMG を開き、<strong>Boreal Installer</strong> をダブルクリックします。インストーラは macOS と同じ言語で開きます。地球儀のアイコンをクリックすると言語を変更できます。「<strong>モニタリング</strong>」→「<strong>Borealをインストール</strong>」→「<strong>Borealを開く</strong>」の順に選びます。Boreal は管理者権限なしで `~/Applications` にインストールされ、冷却は引き続き macOS が管理します。インストーラを終了し、ディスクイメージを取り出します。

メニューバーのアイコンをクリックします。グラフには直近 1 分間の CPU と GPU の温度が表示されます。対応する Apple シリコン搭載 Mac では、「<strong>SoC電力</strong>」にチップの現在の推定消費電力がワット単位で表示されます。Mac 全体の消費電力やバッテリーの減り具合は測定しません。

<strong>0 RPM</strong> はファンが停止していることを示します。横線は測定値を取得できないことを示します。ファンのない Mac ではこの部分は表示されません。[センサーの対応状況](../COMPATIBILITY.md#reading-the-display)をご覧ください。

## メニューバーをカスタマイズする

歯車をクリックするか <strong>⌘,</strong> を押して「<strong>設定</strong>」を開きます。「<strong>言語</strong>」で「<strong>システムに従う</strong>」または希望の言語を選びます。「<strong>メニューバー</strong>」で表示方法を選びます。

- <strong>アイコンと数値</strong> — アイコンと現在の値を表示します。チップの電力が表示されている場合は、それだけを隠すこともできます。
- <strong>アイコンのみ</strong> — アイコンを残し、数値を隠します。
- <strong>すべて非表示</strong> — 項目を取り除きます。再びウインドウを開くには、「アプリケーション」から Boreal を開きます。

macOS が冷却を管理しているときも、アイコンは最も速いファンの回転数に応じて回ります。どのファンからも 0 を超える回転数を取得できないときは停止します。アイコンが非表示のとき、ディスプレイのスリープ中、または「視差効果を減らす」がオンのときはアニメーションを一時停止します。制御が macOS に戻ったことを確認できない場合は、警告が優先されます。

最後のウインドウを閉じると、ウインドウ用のプロセスが終了します。モニタリングは続きます。Boreal を終了するには <strong>⌘Q</strong> を押します。

## Mac でスロットリングが発生しているか確認する

グラフの下の「<strong>スロットリング</strong>」をクリックします。macOS の熱状態、CPU の速度とスケジューリングの上限、GPU の熱による制限のうち、取得できた情報が表示されます。

| 状態 | 意味 |
| --- | --- |
| <strong>検出なし</strong> | 現在は兆候がありません。短時間の低下や単一コアの制限は検出できないことがあります。 |
| <strong>計測中…</strong> | Boreal が比較の基準となる性能を測定しています。 |
| <strong>作動中</strong> | パフォーマンスに影響する深刻または危機的な熱状態を macOS が報告しています。 |
| <strong>作動中 (GPU)</strong> | GPU の温度制御機構が性能の上限を報告しています。 |
| <strong>パフォーマンス低下</strong> | 高負荷時に、負荷のかかっている同じコアクラスタが繰り返し低い性能レベルで動作しています。 |
| <strong>可能性あり (CPU)</strong> | 性能低下と熱負荷の増加が重なったか、CPU が高温のまま性能低下が続いています。これは推定です。 |
| <strong>CPU 制限を確認</strong> | macOS が報告する CPU 速度またはスケジューリングの上限が 100% 未満です。電源管理による場合もあります。 |
| <strong>データなし</strong> | 測定値を取得できません。 |

`Mac17,9` の「<strong>負荷時のCPU</strong>」は実験的な機能です。負荷がかかると約 4 秒ごと、高温時は約 2 秒ごとに確認し、低負荷時は一時停止します。緑は検出なし、黄色は性能低下、オレンジはスロットリングの可能性、赤は制限の確認を表します。概要ではシステムの熱状態と GPU の制限を優先します。詳細に「<strong>CPU制限の兆候</strong>」と表示されただけでは、性能低下を確認したことにはなりません。

検証済みのファン制御プロファイルを使う Mac では、温度が低いときに約 2 秒ごとに 2 回分の測定値をまとめてグラフに表示することがあります。制御と診断は測定のたびに続きます。負荷の上昇、警告、制御の切り替えはすぐに反映されます。モニタリング専用の環境では通常の更新間隔を維持します。

追加の CPU チェックはウインドウが見えている間だけ行います。温度の上昇だけでスロットリングと判定することはありません。[判定に使う情報と制約](../COMPATIBILITY.md#throttling-signals)をご覧ください。

## 実験的なファン制御

「<strong>モニタリングとファン制御</strong>」に対応するのは、ネイティブの arm64 モードで動作する、機種 ID が `Mac17,9` の M5 Pro 搭載 MacBook Pro のみです。別途インストールと管理者の承認が必要です。先に[設定と復旧の手順](../CONTROL.md)をお読みください。通常の使用や互換性の報告には「<strong>モニタリング</strong>」を選んでください。

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="../images/guides/ja-dark.png">
    <img src="../images/guides/ja-light.png" width="480" alt="シミュレーションデータを使ったファン制御の例。開始温度は 85 °C、早めの冷却を選択し、77 °C で制御を macOS に戻す設定">
  </picture>
</p>

「<strong>自動冷却</strong>」をオンにし、「<strong>開始温度</strong>」で 75、80、85 °C のいずれかを選びます。自動復帰がオンの場合、復帰温度以下の状態が 10 秒続くと制御が macOS に戻ります。負荷が再び上がると、確認にさらに最大 3 秒かかることがあります。自動復帰がオフの場合は、温度が下がっても制御は戻りません。手動で戻すには「<strong>自動冷却</strong>」をオフにし、macOS が制御していることを確認します。

「<strong>macOSに戻す</strong>」の横にあるスイッチで自動復帰を切り替えます。温度をクリックして整数を入力し、<strong>Return</strong> を押すか別の項目に移動すると保存されます。<strong>Esc</strong> でキャンセルできます。無効な値は元に戻ります。開始温度が 85 °C の場合、55–84 °C の範囲で 1 °C 刻みに設定できます。開始温度を変更しても温度差は維持されます。

[ファンカーブ](../images/guides/ja-curve.png)の基準は CPU と GPU のうち高い方の温度です。例えば開始温度が 85 °C、復帰温度が 77 °C のとき、「<strong>早めに</strong>」を選ぶと、チップの消費電力が 3 秒間 35 W 以上であれば 78 °C から冷却を始められます。

カーブで調整するのはファンの動作です。チップの出荷時の温度制限は変わりません。実際の最高温度は負荷と冷却能力によって決まります。[M5 Pro の 3 分間のテスト](benchmark.md)で温度、性能、回転数を比較できます。

## アップデートを確認する

バージョン 2.30 以降では、Boreal の起動中に 1 日 1 回、GitHub で新しい安定版を確認します。自動確認を止めるには設定で「<strong>毎日アップデートを確認</strong>」をオフにします。手動で確認するには、設定またはメニューバーのアイコンを右クリックしたときのメニューで「<strong>アップデートを確認…</strong>」を選びます。2.29 以前の場合は一度だけ[インストーラを手動でダウンロード](https://github.com/NeverStock/Boreal/releases/latest)してください。

1. バージョン、ファイルサイズ、GitHub での公開言語で書かれたリリースノートを確認します。延期するには「<strong>後で</strong>」、詳細を見るには「<strong>GitHub で表示</strong>」を選びます。
2. 「<strong>ダウンロード</strong>」を選びます。Boreal は DMG のサイズと SHA-256 を GitHub のリリース情報と照合します。一致すればファイルの完全性を確認できますが、配布者の身元は確認できません。[セキュリティ上の注意](../SECURITY.md#release-checks)をお読みください。
3. 信頼できるビルドであれば「<strong>インストーラを開く</strong>」をクリックします。Boreal はイメージを再検証し、macOS にインストーラを開くよう要求します。Gatekeeper は有効のままにしてください。マルウェアや破損の警告が出たら中止してください。
4. ファン制御を使っている場合は、先に[保護された環境の更新手順](../CONTROL.md#set-up-from-the-disk-image)に従い、制御が macOS に戻ったことを確認します。<strong>⌘Q</strong> で Boreal を終了してから「<strong>Borealをアップデート</strong>」を選びます。保護されたファイルには管理者の承認が必要です。アプリを開き直し、インストーラを終了してイメージを取り出します。

## アップデート、復元、削除

信頼できる DMG を保管してください。以下は `~/Applications` にインストールした「<strong>モニタリング</strong>」用の手順です。保護された環境では[システムの復旧手順](../CONTROL.md)に従ってください。

- Boreal を終了し、[新しいイメージを検証](../SECURITY.md)して <strong>Boreal Installer</strong> を開き、「<strong>Borealをアップデート</strong>」を選びます。以前のバージョンは `~/Applications/.Boreal.previous` に保存されます。次回の更新前に別の場所に移してください。
- Boreal を終了し、インストーラで「<strong>操作</strong>」→「<strong>以前のバージョンに戻す</strong>」を選びます。現在のバージョンがバックアップになります。
- 「<strong>ログイン時に開く</strong>」をオフにして Boreal を終了し、「<strong>操作</strong>」→「<strong>Borealを削除…</strong>」を選びます。設定とバックアップは残ります。

## 互換性を報告する

[Issues → New issue → Mac compatibility report](https://github.com/NeverStock/Boreal/issues/new?template=01-mac-compatibility.yml) を選びます。特にファンのない Mac や Intel 搭載 Mac からの報告が役立ちます。[報告手順](../COMPATIBILITY.md#share-a-result)に従い、シリアル番号、ユーザ名などの個人情報を含めないでください。

[Boreal のトップに戻る](../README.md) | [リリースノート](../CHANGELOG.md) | [セキュリティの問題を報告](../SECURITY.md#reporting)
