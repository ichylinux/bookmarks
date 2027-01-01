---
title: "Mastodonのガジェット非表示"
slug: "mastodonのガジェット非表示"
session_date: 2027-01-02
date: 2027-01-02
session_id: "mastodonのガジェット非表示/2027-01-02/1"
sessions:
  - "mastodonのガジェット非表示/2027-01-02/1"
status: draft
---

# RETRO: Mastodonのガジェット非表示

## 対象セッション

- slug: mastodonのガジェット非表示
- セッション開始日: 2027-01-02

## 決定と理由

<!-- 決定ごとに1ブロック。「背景・決定・理由・影響」は ADR に切り出せる形で書く。理由が書けない決定は D-### にしない。 -->

### D-001 Mastodonアカウントの非表示は hidden 列で持ち、一覧から既存の update で切り替える

- 背景: Mastodon管理画面には削除しかなく、登録を残したままダッシュボードから外せなかった。フィードには同じ日に非表示機能が入った。
- 決定: mastodon_accounts に hidden（NOT NULL、既定 false）を追加し、Portal で除外する。一覧には残し、薄い色と「非表示」の表記で区別する。編集フォームと設定ダイアログには項目を足さない。
- 理由: ユーザがフィードで確定した見せ方と揃い、既存の権限確認をそのまま使えるため。
- 影響: 既存アカウントは表示のまま。CSS のクラスは、フィード側が並行して編集中だったため共用せず mastodon_accounts.css.scss に分けた。

## 学び・教訓

- daddy gem の assert_selector / assert_no_selector は exact_text、count、visible などのオプションを無視する。条件付きの確認には assert has_selector? / has_no_selector? / has_no_link? を使う。

## 再利用できるパターン

- ガジェットの非表示は、hidden 列、not_hidden scope、Portal の絞り込み、一覧の切り替えリンク、ja / en の文言、Cucumber の非表示と再表示のシナリオで一式になる。

## 想定外だったこと

- PATCH も再描画も成功しているのに、Cucumber の assert_no_selector だけが失敗した。原因は上のオプション無視だった。

## 次回への申し送り

- 非表示の間にダッシュボードを並べ替えると元の配置は残らず、再表示では列の先頭側に出る。位置の維持は要件に無く、対応していない。
