// X ガジェットの Ajax 取得を 1 本の待ち行列で直列化する。
// enqueue / runNow は DOM と jQuery を読まない。
// ブラウザは window.xFetchQueue、テストは createXFetchQueue を使う。
// window.xFetchQueue を別ファイルで再代入しないこと。
(function(root) {
  'use strict';

  function normalizePart(part) {
    const key = Number(part);
    return Number.isFinite(key) ? key : Number.POSITIVE_INFINITY;
  }

  function normalizeOrder(order) {
    if (Array.isArray(order)) {
      if (order.length === 0) return [Number.POSITIVE_INFINITY];
      return order.map(normalizePart);
    }
    return [normalizePart(order)];
  }

  // 負なら left が先。0 は同順（呼び出し側は到着順を保つ）。
  function compareOrders(left, right) {
    const length = Math.max(left.length, right.length);
    for (let i = 0; i < length; i++) {
      const a = i < left.length ? left[i] : 0;
      const b = i < right.length ? right[i] : 0;
      if (a !== b) return a < b ? -1 : 1;
    }
    return 0;
  }

  function createXFetchQueue() {
    const pending = [];
    let running = false;

    function enqueue(order, task) {
      const item = { order: normalizeOrder(order), task: task };
      let index = pending.length;
      while (index > 0 && compareOrders(pending[index - 1].order, item.order) > 0) {
        index -= 1;
      }
      pending.splice(index, 0, item);
      pump();
    }

    function runNow(task) {
      task();
    }

    function pump() {
      if (running) return;
      const item = pending.shift();
      if (!item) return;
      running = true;

      let settled = false;
      function finish() {
        if (settled) return;
        settled = true;
        running = false;
        pump();
      }

      let result;
      try {
        result = item.task();
      } catch {
        finish();
        return;
      }

      // then が同期的に例外を投げても実行中のままにしない。
      // 応答が返らない取得は、呼び出し側が timeout で thenable を拒否して次へ進む。
      if (result && typeof result.then === 'function') {
        try {
          result.then(finish, finish);
        } catch {
          finish();
        }
        return;
      }
      finish();
    }

    return {
      enqueue: enqueue,
      runNow: runNow
    };
  }

  root.xFetchQueue = createXFetchQueue();

  if (typeof module !== 'undefined' && module.exports) {
    module.exports = { createXFetchQueue: createXFetchQueue };
  }
})(typeof window !== 'undefined' ? window : globalThis);
