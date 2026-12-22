const test = require('node:test')
const assert = require('node:assert/strict')
const { hasNewHealthCall } = require('./gateway-upgrade.test.cjs')
test('each gateway boot requires a new call even when the prior boot called twice', () => {
  let count = 0
  const firstBaseline = count
  count += 2
  assert(hasNewHealthCall(count, firstBaseline))
  const secondBaseline = count
  assert(count >= 2, 'counterexample would pass the old boot+1 cumulative check')
  assert.equal(hasNewHealthCall(count, secondBaseline), false, 'second boot made no call')
  count++
  assert(hasNewHealthCall(count, secondBaseline), 'second boot now has its own call')
})
test('zero calls and unchanged counts never establish a boot hook', () => {
  assert.equal(hasNewHealthCall(0, 0), false)
  assert.equal(hasNewHealthCall(5, 5), false)
  assert(hasNewHealthCall(6, 5))
})
