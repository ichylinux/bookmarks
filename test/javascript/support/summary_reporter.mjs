// bin/test-js 用レポーター。spec 出力のあとに、失敗したテストの一覧を
// rails test の「Failed tests」のように末尾へまとめる。
import { relative } from 'node:path';
import { Readable } from 'node:stream';
import { spec as Spec } from 'node:test/reporters';

const SUBTESTS_FAILED = 'subtestsFailed';

export default async function* summaryReporter(source) {
  const failures = [];
  const titles = [];

  async function* tap() {
    for await (const event of source) {
      const { type, data } = event;
      if (type === 'test:start') {
        titles[data.nesting] = data.name;
        titles.length = data.nesting + 1;
      } else if (type === 'test:fail') {
        if (data.details?.error?.failureType !== SUBTESTS_FAILED) {
          failures.push({
            file: data.file,
            line: data.line,
            name: [...titles.slice(0, data.nesting), data.name].join(' > '),
            message: String(data.details?.error?.cause?.message ?? data.details?.error?.message ?? '').split('\n')[0]
          });
        }
      }
      yield event;
    }
  }

  yield* Readable.from(tap()).compose(new Spec());

  if (failures.length === 0) return;

  let out = `\n失敗したテスト（${failures.length} 件）:\n\n`;
  for (const failure of failures) {
    const location = failure.file ? `${relative(process.cwd(), failure.file)}:${failure.line}` : '';
    out += `  ✖ ${failure.name}\n`;
    if (location) out += `      ${location}\n`;
    if (failure.message) out += `      ${failure.message}\n`;
  }
  yield out;
}
