---
genre: "OAuth時の二段階認証スキップ設定"
slug: "oauth-2fa-skip"
---

# OAuth時の二段階認証スキップ設定

## ADR-001 スキップ設定は全 OAuth プロバイダ共通の1フラグ（users 列）にする

- id: ADR-001
- status: accepted
- source: oauth時の二段階認証スキップ設定 D-001
- 背景: OAuth ログインでも Bookmarks 側 TOTP が毎回求められる。プロバイダ別設定も選択肢だった。
- 決定: 全プロバイダ共通の ON/OFF 1つ。既定 OFF。2FA と OAuth 連携の両方がある既存ユーザーは ON で移行する。
- 理由: ユーザーが共通の1設定を選択した（確定）。
- 影響: users 列とマイグレーション2本。プロバイダ別設定は対象外。

## ADR-002 スキップは OAuth ログイン時だけ効かせ、パスワードログインは従来どおり 2FA 必須にする

- id: ADR-002
- status: accepted
- source: oauth時の二段階認証スキップ設定 D-002
- 背景: 同じ設定がパスワードログインにも及ぶ可能性があった。
- 決定: OAuth コールバックでだけスキップ判定する。パスワードログインは毎回 TOTP。
- 理由: ユーザーが確定。IdP 認証を信頼するのは OAuth 経路に限る。
- 影響: sessions 側はテストで維持を確認。

## ADR-003 設定は全ユーザーに表示し、2FA 無効でも保存可。2FA 無効化・OAuth 解除でも値は保持する

- id: ADR-003
- status: accepted
- source: oauth時の二段階認証スキップ設定 D-003
- 背景: 表示条件の限定や、解除時のリセットも選択肢だった。
- 決定: 誰にでも表示する。効くのは 2FA 有効かつ OAuth ログイン時のみ。解除しても値は保持する。
- 理由: ユーザーが確定。条件が揃えば再び効く。
- 影響: 2FA 無効時の ON 保存で OTP を求められない設計が必要になった（D-004）。

## ADR-004 ON にするときだけ現在の TOTP を検証し、2FA 無効時は検証を省略する

- id: ADR-004
- status: accepted
- source: oauth時の二段階認証スキップ設定 D-004
- 背景: 当初実装は ON 時に常に TOTP を要求した。2FA 無効ユーザーの otp_secret は認証アプリ未登録で、有効な OTP を作れない。
- 決定: OFF は OTP 不要。ON は 2FA 有効時のみ OTP 検証し、2FA 無効時は検証せず保存する。
- 理由: 2FA 無効時は設定が効かないので安全で、D-003 の「2FA 無効でも保存可」と両立する。
- 影響: PreferencesController#update の分岐とテスト追加。

## ADR-005 ON 時の OTP 検証に rate_limit を掛ける

- id: ADR-005
- status: accepted
- source: oauth時の二段階認証スキップ設定 D-005
- 背景: 同等の検証をする 2FA 設定コントローラには rate_limit があるが、設定更新には無かった。
- 決定: OTP 検証が起きるリクエストにだけ rate_limit（`otp-oauth-skip`）を適用する。
- 理由: 盗まれたセッションで 6 桁を総当たりされ、成功すると 2FA 無しの OAuth ログインが恒久化する。
- 影響: 制限超過のテストを追加。

