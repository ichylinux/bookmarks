# ADR 索引

ジャンルと ADR の一覧。状態と所在はこのディレクトリのファイルから作る。手で編集しない。

| ジャンル | ADR | 見出し | 状態 | 所在 |
| --- | --- | --- | --- | --- |
| 履歴一覧の字体階層 | [ADR-001](history-font.md#adr-001-履歴の字体差の正は-common-に置く) | 履歴の字体差の正は common に置く | accepted | history-font.md |
| 履歴一覧の字体階層 | [ADR-002](history-font.md#adr-002-タイトルも-0875rem-を明示する) | タイトルも 0.875rem を明示する | accepted | history-font.md |
| 履歴一覧の字体階層 | [ADR-003](history-font.md#adr-003-メタ色と-simple-のレイアウトは維持する) | メタ色と simple のレイアウトは維持する | accepted | history-font.md |
| 管理ユーザー90日非活動フィルタ | [ADR-001](inactive-activity-filter.md#adr-001-最終活動日時は-last_sign_in_at-と列挙テーブル活動時刻の最大のうち新しい方) | 最終活動日時は last_sign_in_at と列挙テーブル活動時刻の最大のうち新しい方 | superseded | inactive-activity-filter.md |
| 管理ユーザー90日非活動フィルタ | [ADR-002](inactive-activity-filter.md#adr-002-活動対象テーブルを定数で列挙し、oauth_identities-と-x_api_calls-は対象外) | 活動対象テーブルを定数で列挙し、oauth_identities と x_api_calls は対象外 | accepted | inactive-activity-filter.md |
| 管理ユーザー90日非活動フィルタ | [ADR-003](inactive-activity-filter.md#adr-003-管理一覧は-filterinactive_activity-に切り替え、旧-inactive_sign_in-は互換しない) | 管理一覧は filter=inactive_activity に切り替え、旧 inactive_sign_in は互換しない | accepted | inactive-activity-filter.md |
| 管理ユーザー90日非活動フィルタ | [ADR-004](inactive-activity-filter.md#adr-004-最終活動日時の判定に-current_sign_in_at-を含める) | 最終活動日時の判定に current_sign_in_at を含める | accepted | inactive-activity-filter.md |
| OAuth時の二段階認証スキップ設定 | [ADR-001](oauth-2fa-skip.md#adr-001-スキップ設定は全-oauth-プロバイダ共通の1フラグ（users-列）にする) | スキップ設定は全 OAuth プロバイダ共通の1フラグ（users 列）にする | accepted | oauth-2fa-skip.md |
| OAuth時の二段階認証スキップ設定 | [ADR-002](oauth-2fa-skip.md#adr-002-スキップは-oauth-ログイン時だけ効かせ、パスワードログインは従来どおり-2fa-必須にする) | スキップは OAuth ログイン時だけ効かせ、パスワードログインは従来どおり 2FA 必須にする | accepted | oauth-2fa-skip.md |
| OAuth時の二段階認証スキップ設定 | [ADR-003](oauth-2fa-skip.md#adr-003-設定は全ユーザーに表示し、2fa-無効でも保存可。2fa-無効化・oauth-解除でも値は保持する) | 設定は全ユーザーに表示し、2FA 無効でも保存可。2FA 無効化・OAuth 解除でも値は保持する | accepted | oauth-2fa-skip.md |
| OAuth時の二段階認証スキップ設定 | [ADR-004](oauth-2fa-skip.md#adr-004-on-にするときだけ現在の-totp-を検証し、2fa-無効時は検証を省略する) | ON にするときだけ現在の TOTP を検証し、2FA 無効時は検証を省略する | accepted | oauth-2fa-skip.md |
| OAuth時の二段階認証スキップ設定 | [ADR-005](oauth-2fa-skip.md#adr-005-on-時の-otp-検証に-rate_limit-を掛ける) | ON 時の OTP 検証に rate_limit を掛ける | accepted | oauth-2fa-skip.md |
| Xガジェット逐次取得キュー | [ADR-001](x-gadget-queue.md#adr-001-待ち行列は全カラム共通の1本、dom順に同時1件) | 待ち行列は全カラム共通の1本、DOM順に同時1件 | accepted | x-gadget-queue.md |
| Xガジェット逐次取得キュー | [ADR-002](x-gadget-queue.md#adr-002-キューに載せるのは-x-ガジェットの初回取得だけ) | キューに載せるのは X ガジェットの初回取得だけ | accepted | x-gadget-queue.md |
| Xガジェット逐次取得キュー | [ADR-003](x-gadget-queue.md#adr-003-途中の失敗はそのガジェットにエラー表示して後続を続行、リトライも固定待機もしない) | 途中の失敗はそのガジェットにエラー表示して後続を続行、リトライも固定待機もしない | accepted | x-gadget-queue.md |
| Xガジェット逐次取得キュー | [ADR-004](x-gadget-queue.md#adr-004-設定ダイアログ保存後の再読込はキューの順番を待たず即時実行) | 設定ダイアログ保存後の再読込はキューの順番を待たず即時実行 | accepted | x-gadget-queue.md |
| Xガジェット逐次取得キュー | [ADR-005](x-gadget-queue.md#adr-005-js-テスト基盤は-redfarm-を参考に-nodetest--bintest-js、npm-依存なし) | JS テスト基盤は Redfarm を参考に node:test + `bin/test-js`、npm 依存なし | accepted | x-gadget-queue.md |
