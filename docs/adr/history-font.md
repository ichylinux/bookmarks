---
genre: "履歴一覧の字体階層"
slug: "history-font"
---

# 履歴一覧の字体階層

## ADR-001 履歴の字体差の正は common に置く

- id: ADR-001
- status: accepted
- source: 履歴フォント階層全テーマ適用 D-001
- 背景: 履歴一覧のタイトルとメタの字体差は simple にだけあり、他テーマでは同じに見える。common の `.history-meta` は 0.875rem のままで、デスクトップ本文 14px と同じ見た目になる。modern と classic に history 専用の font-size 上書きは無い。
- 決定: common の `.history-entry > a` を 0.875rem、`.history-meta` を 0.8125rem にする。simple の同じ font-size 宣言は外す。modern と classic には history 専用の上書きを足さない。
- 理由: ノート本文 0.875rem / タイムスタンプ 0.8125rem と同じ段差を、テーマファイルへ複製せず common に置く。テーマごとに書くと modern / classic に専用上書きが増え、依頼と違う。
- 影響: 変更は common と simple の font-size、および可読性の契約テストに限る。simple の grid、line-height、white-space、枠線、`color: #777` は残る。ビュー、コントローラ、文言、ページネーション、フィルタは変えない。

## ADR-002 タイトルも 0.875rem を明示する

- id: ADR-002
- status: accepted
- source: 履歴フォント階層全テーマ適用 D-002
- 背景: メタだけ 0.8125rem にし、タイトルは継承のままにする案があった。
- 決定: タイトルリンクも 0.875rem を明示し、タイトルとメタの両方を rem にする。
- 理由: 文字サイズ設定で本文が 0.8125rem 以下になると、継承のタイトルよりメタが大きくなる。rem は html のルート文字サイズに追従し、body の `--font-size-scale` には追従しない。ノートの既存契約と同じ。
- 影響: small / medium / large は body の scale であり rem の基準ではない。ルートはブラウザ既定（通常 16px）が前提。メタだけがタイトルより大きくなる経路は閉じる。

## ADR-003 メタ色と simple のレイアウトは維持する

- id: ADR-003
- status: accepted
- source: 履歴フォント階層全テーマ適用 D-003
- 背景: メタ色をテーマ間で揃えるか、simple の line-height・余白・2行グリッドを common に寄せるかが残っていた。
- 決定: 揃えない。common の `#666` と simple の `#777` は維持する。simple は font-size 行だけ外し、レイアウト宣言は残す。
- 理由: 依頼は字体差であり、色とレイアウトは範囲外とした。
- 影響: テーマ間でメタ色は `#666` と `#777` のまま分かれる。simple の2行グリッドは残る。

