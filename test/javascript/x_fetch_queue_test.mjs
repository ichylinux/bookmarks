import { createRequire } from 'node:module';
import { describe, test } from 'node:test';
import assert from 'node:assert/strict';

const require = createRequire(import.meta.url);
const { createXFetchQueue } = require('../../app/assets/javascripts/x_fetch_queue.js');

function deferred() {
  let resolve;
  const promise = new Promise((res) => {
    resolve = res;
  });
  return { promise, resolve };
}

describe('X 取得キューの順序', () => {
  test('未開始の数値キーは昇順に始まる', async () => {
    const queue = createXFetchQueue();
    const log = [];
    const gate = deferred();
    queue.enqueue(-1, () => gate.promise);
    queue.enqueue(30, () => { log.push(30); });
    queue.enqueue(10, () => { log.push(10); });
    queue.enqueue(20, () => { log.push(20); });
    assert.deepEqual(log, []);

    gate.resolve();
    await gate.promise;
    assert.deepEqual(log, [10, 20, 30]);
  });

  test('未開始の配列キーはカラム順、カラム内順に始まる', async () => {
    const queue = createXFetchQueue();
    const log = [];
    const gate = deferred();
    queue.enqueue(-1, () => gate.promise);
    queue.enqueue([1, 0], () => { log.push('c1'); });
    queue.enqueue([0, 1], () => { log.push('c0b'); });
    queue.enqueue([0, 0], () => { log.push('c0a'); });
    assert.deepEqual(log, []);

    gate.resolve();
    await gate.promise;
    assert.deepEqual(log, ['c0a', 'c0b', 'c1']);
  });

  test('同じ順序キーは到着順に始まる', async () => {
    const queue = createXFetchQueue();
    const log = [];
    const gate = deferred();
    queue.enqueue(0, () => gate.promise);
    queue.enqueue(1, () => { log.push('a'); });
    queue.enqueue(1, () => { log.push('b'); });
    queue.enqueue(1, () => { log.push('c'); });
    assert.deepEqual(log, []);

    gate.resolve();
    await gate.promise;
    assert.deepEqual(log, ['a', 'b', 'c']);
  });

  test('実行中の項目はより小さい順序キーでは中断されない', () => {
    const queue = createXFetchQueue();
    const log = [];
    queue.enqueue(5, () => {
      log.push(5);
      return new Promise(() => {});
    });
    queue.enqueue(1, () => { log.push(1); });
    assert.deepEqual(log, [5]);
  });
});

function jqueryThenable() {
  let done;
  let fail;
  return {
    thenable: {
      then(onDone, onFail) {
        done = onDone;
        fail = onFail;
      }
    },
    resolve() {
      done();
    },
    reject() {
      fail();
    }
  };
}

describe('X 取得キューの直列性', () => {
  test('jQuery の then(done, fail) だけの thenable でも直列になる', () => {
    const queue = createXFetchQueue();
    const log = [];
    const gate = jqueryThenable();
    queue.enqueue(0, () => {
      log.push('a');
      return gate.thenable;
    });
    queue.enqueue(1, () => { log.push('b'); });
    assert.deepEqual(log, ['a']);

    gate.resolve();
    assert.deepEqual(log, ['a', 'b']);
  });

  test('jQuery 形 thenable の拒否でも次を始める', () => {
    const queue = createXFetchQueue();
    const log = [];
    const gate = jqueryThenable();
    queue.enqueue(0, () => {
      log.push('a');
      return gate.thenable;
    });
    queue.enqueue(1, () => { log.push('b'); });
    assert.deepEqual(log, ['a']);

    gate.reject();
    assert.deepEqual(log, ['a', 'b']);
  });

  test('then が同期的に例外を投げても次の enqueue は開始できる', () => {
    const queue = createXFetchQueue();
    const log = [];
    queue.enqueue(0, () => {
      log.push('a');
      return {
        then() {
          throw new Error('then');
        }
      };
    });
    queue.enqueue(1, () => { log.push('b'); });
    assert.deepEqual(log, ['a', 'b']);
  });

  test('前が終わるまで次を開始せず、終わった同じターンに次を始める', async () => {
    const queue = createXFetchQueue();
    const log = [];
    const gate = deferred();
    queue.enqueue(0, () => {
      log.push('a');
      return gate.promise;
    });
    queue.enqueue(1, () => { log.push('b'); });
    assert.deepEqual(log, ['a']);

    gate.resolve();
    await gate.promise;
    assert.deepEqual(log, ['a', 'b']);
  });
});

describe('X 取得キューの失敗', () => {
  test('拒否されても追加の待ちなしで次を始める', async () => {
    const queue = createXFetchQueue();
    const log = [];
    queue.enqueue(0, () => {
      log.push('a');
      return Promise.reject(new Error('401'));
    });
    queue.enqueue(1, () => { log.push('b'); });
    assert.deepEqual(log, ['a']);

    await Promise.resolve();
    assert.deepEqual(log, ['a', 'b']);
  });

  test('例外のあとでも次の enqueue は開始できる', () => {
    const queue = createXFetchQueue();
    const log = [];
    queue.enqueue(0, () => {
      log.push('a');
      throw new Error('boom');
    });
    queue.enqueue(1, () => { log.push('b'); });
    assert.deepEqual(log, ['a', 'b']);
  });
});

describe('X 取得キューの即時実行', () => {
  test('runNow は実行中のキューを待たない', () => {
    const queue = createXFetchQueue();
    const log = [];
    queue.enqueue(0, () => {
      log.push('queued');
      return new Promise(() => {});
    });
    queue.runNow(() => { log.push('now'); });
    assert.deepEqual(log, ['queued', 'now']);
  });

  test('runNow のあとでもキューは 1 件ずつ', async () => {
    const queue = createXFetchQueue();
    const log = [];
    const gate = deferred();
    queue.enqueue(0, () => {
      log.push('a');
      return gate.promise;
    });
    queue.runNow(() => { log.push('now'); });
    queue.enqueue(1, () => { log.push('b'); });
    assert.deepEqual(log, ['a', 'now']);

    gate.resolve();
    await gate.promise;
    assert.deepEqual(log, ['a', 'now', 'b']);
  });
});

describe('X 取得キューの待ちなし', () => {
  test('待ちが無ければ enqueue の戻り前に task を開始する', () => {
    const queue = createXFetchQueue();
    let started = false;
    queue.enqueue(0, () => {
      started = true;
      return new Promise(() => {});
    });
    assert.equal(started, true);
  });

  test('別のキューが実行中でも新しいキューは待たない', () => {
    const busy = createXFetchQueue();
    const fresh = createXFetchQueue();
    busy.enqueue(0, () => new Promise(() => {}));
    let started = false;
    fresh.enqueue(0, () => {
      started = true;
      return new Promise(() => {});
    });
    assert.equal(started, true);
  });
});
