---
genre: "管理ユーザー90日非活動フィルタ"
slug: "inactive-activity-filter"
---

# 管理ユーザー90日非活動フィルタ

## ADR-001 最終活動日時は last_sign_in_at と列挙テーブル活動時刻の最大のうち新しい方

- id: ADR-001
- status: accepted
- source: 管理ユーザー90日非活動フィルタ D-001
- 背景: 管理画面の休眠絞り込みが `last_sign_in_at` のみだったため、remember ログインで再サインインせず利用しているユーザーが未ログイン扱いになりやすかった。
- 決定: 最終活動日時は `last_sign_in_at` と、列挙したユーザーデータテーブル上の活動時刻の最大値のうち新しい方とする。`visited_links` は `visited_at` を用いる。`User.inactive_activity(days)` は、最終活動日時が NULL（いずれのソースも無い）または `days` 日前より古いユーザーを返す。既定日数は 90。
- 理由: remember ログイン利用と、閲覧以外の操作のみの利用も休眠判定に含めるため。最終活動は `last_sign_in_at` と主要ユーザーデータ（閲覧履歴・ブックマーク・タスク・メモ等）の更新時刻の最大の新しい方とする、と確定した。
- 影響: 管理一覧の休眠判定はサインイン時刻だけでは決まらない。`last_sign_in_at` が 91 日前でも、10 日前の `visited_links.visited_at` を持つユーザーは `inactive_activity(90)` に含まれない。サインインもユーザーデータ活動も無いユーザー、および最終活動が 91 日前のユーザーは含まれる。

## ADR-002 活動対象テーブルを定数で列挙し、oauth_identities と x_api_calls は対象外

- id: ADR-002
- status: accepted
- source: 管理ユーザー90日非活動フィルタ D-002
- 背景: 「主要ユーザーデータ」の範囲をコードとテストで固定しないと、休眠判定の境界が実装ごとにずれる。
- 決定: 活動データ対象は `bookmarks`, `bookmarklets`, `feeds`, `notes`, `todos`, `visited_links`, `portals`, `portal_layouts`, `mastodon_accounts`, `x_accounts`, `preferences`（いずれも `user_id` で紐づく行）。`oauth_identities` と `x_api_calls` は対象外。集合は `User::INACTIVE_ACTIVITY_SOURCES` のような定数配列で固定し、モデルテストの期待配列と同期する。
- 理由: 活動データ対象テーブル集合をコード上で列挙し、モデルテストで境界を固定するため。
- 影響: 対象テーブルを増減するときは定数とテスト側の期待配列を同時に更新する。`oauth_identities` と `x_api_calls` の行更新は最終活動に入らない。

## ADR-003 管理一覧は filter=inactive_activity に切り替え、旧 inactive_sign_in は互換しない

- id: ADR-003
- status: accepted
- source: 管理ユーザー90日非活動フィルタ D-003
- 背景: URL と表示を活動基準に揃える。新規リリース扱いとし、旧パラメータは捨てる。
- 決定: 管理ユーザー一覧は `filter=inactive_activity` のとき `inactive_activity` スコープを適用する。見出し・フィルタリンク文言は「90日以上活動なし」（英: No activity 90+ days）。旧 `inactive_sign_in` のリダイレクト・別名互換は行わない。`inactive_sign_in` スコープは残さない。ja/en の管理一覧に `title_inactive_activity` と `filter_inactive_activity` を定義し、旧 `*_inactive_sign_in` キーは管理一覧で参照しない。
- 理由: `filter=inactive_activity` に変更し、文言は「90日以上活動なし」。旧 `inactive_sign_in` のリダイレクト・別名互換は不要、と確定した。
- 影響: クエリパラメータ値だけが変わる。既存の admin 認可はそのまま。旧 `filter=inactive_sign_in` の URL は新しい絞り込みに繋がらない。

