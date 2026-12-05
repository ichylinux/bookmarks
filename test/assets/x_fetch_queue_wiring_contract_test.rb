require 'test_helper'

# ビューの初回取得が待ち行列に載ること、無応答は既存の失敗表示で次へ進むこと、
# 設定保存後の X 再読込だけが即時実行であることをソースで固定する。
class XFetchQueueWiringContractTest < ActiveSupport::TestCase
  def setup
    @view = Rails.root.join('app/views/welcome/_x_account.html.erb').read
    @settings = Rails.root.join('app/assets/javascripts/gadget_header_settings.js').read
  end

  test 'initial fetch enqueues inside portalLazy.register with a dom order key' do
    assert_match(
      /window\.portalLazy\.register\([\s\S]*?window\.xFetchQueue\.enqueue\(xAccountDomOrder\(\),\s*function\(\)/,
      @view,
      'initial X fetch must call xFetchQueue.enqueue(xAccountDomOrder()) inside portalLazy.register'
    )
    callback = register_callback_body(@view)
    assert callback, 'portalLazy.register callback must have a matching closing brace'
    assert_includes(
      callback,
      'window.xFetchQueue.enqueue(',
      'enqueue must sit inside the portalLazy.register callback so hidden mobile columns stay off the queue'
    )
    assert_includes(
      @view,
      'if (gadgets[i].id === gadgetId) return [columnIndex, i];',
      'order key must be [columnIndex, indexInColumn] when the gadget is in the column'
    )
    assert_includes(
      @view,
      'return [Number.MAX_SAFE_INTEGER];',
      'missing gadget must use the tail key [Number.MAX_SAFE_INTEGER]'
    )
    refute_includes @view, 'xFetchQueue.runNow'
  end

  test 'initial fetch times out into the existing fail path' do
    assert_includes(
      @view,
      'timeout: 30000',
      'a request that never responds must abort so the queue can start the next gadget'
    )
    assert_match(
      /\.done\(function\(html\) \{\s*try \{[\s\S]*?\.html\(html\);/,
      @view,
      'a thrown render callback must not break the jQuery callback chain'
    )
    assert_match(
      /\.fail\(function\(xhr\) \{\s*try \{[\s\S]*?data\('fetchFailedMessage'\)/,
      @view,
      'timeout and transport errors must show data-fetch-failed-message'
    )
  end

  test 'settings reload runs x accounts immediately and leaves other gadgets on request()' do
    assert_match(
      /if \(domPrefix === 'x_account_' && window\.xFetchQueue\) \{\s*window\.xFetchQueue\.runNow\(request\);\s*return;\s*\}\s*request\(\);/,
      @settings,
      'only x_account_ reloads use runNow; every other gadget calls request() directly'
    )
    refute_includes @settings, 'xFetchQueue.enqueue'
  end

  private

  # 行コメントを除き、register の function() { から対応する } までを返す。
  def register_callback_body(source)
    stripped = source.lines.map { |line| line.lstrip.start_with?('//') ? "\n" : line }.join
    call_at = stripped.index('window.portalLazy.register(')
    return nil unless call_at

    marker = 'function() {'
    function_at = stripped.index(marker, call_at)
    return nil unless function_at

    open_brace = function_at + marker.length - 1
    depth = 0
    i = open_brace
    while i < stripped.length
      case stripped[i]
      when '{'
        depth += 1
      when '}'
        depth -= 1
        return stripped[(open_brace + 1)...i] if depth.zero?
      end
      i += 1
    end
    nil
  end
end
