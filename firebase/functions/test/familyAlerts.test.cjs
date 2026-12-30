const test = require("node:test");
const assert = require("node:assert/strict");
const { alertTransition } = require("../lib/familyAlerts.js");
const { zonedInstant } = require("../lib/missedDoseJob.js");

test("alerts only on missed and low-stock transitions", () => {
  assert.equal(alertTransition("missed", undefined, {status: "missed"}), true);
  assert.equal(alertTransition("missed", {status: "missed"}, {status: "missed"}), false);
  assert.equal(alertTransition("stock", {quantity: 11, alertAt: 10}, {quantity: 10, alertAt: 10}), true);
  assert.equal(alertTransition("stock", {quantity: 9, alertAt: 10}, {quantity: 8, alertAt: 10}), false);
  assert.equal(alertTransition("stock", {quantity: 10}, undefined), false);
});

test("wall times use the saved time zone", () => {
  assert.equal(zonedInstant({year: 2026, month: 12, day: 30, hour: 8, minute: 0},
    "Asia/Kathmandu").toISOString(), "2026-12-30T02:15:00.000Z");
  assert.equal(zonedInstant({year: 2026, month: 3, day: 8, hour: 2, minute: 30},
    "America/New_York"), null);
});
