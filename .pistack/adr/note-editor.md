---
genre: "ノート編集欄"
slug: "note-editor"
---

# ノート編集欄

## ADR-001 ノート編集欄は全画面幅で既存の JS により本文の高さに合わせる

- id: ADR-001
- status: accepted
- source: ノート編集欄の高さ自動調整 D-001
- 背景: 高さの自動調整が幅767px以下でしか動かず、デスクトップは rows 3 と CSS の min-height のままで、長いノートの編集時に手で広げる必要があった。
- 決定: `note_gadget.js` の既存の `autoResizeTextarea` を全画面幅で使う。box-sizing が border-box なので枠線分を足す。CSS の `field-sizing: content` は使わない。新規メモの入力欄は対象外。
- 理由: `field-sizing: content` は未対応ブラウザが残り、既存の JS と二重になる。
- 影響: 既存ノートの編集欄は本文がスクロールなしで収まる高さで開き、短い本文では既定の高さを下回らない。データ・API・権限・テーマの見た目は変わらない。

