import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const source = readFileSync(
  new URL(
    "../../app/javascript/controllers/research_chat_controller.js",
    import.meta.url,
  ),
  "utf8",
);
const Chat = new Function(
  "Controller",
  "createConsumer",
  source.replace(/^import .*$/gm, "").replace("export default", "return"),
);

test("only connected settled chats use conditional checks; disconnect restores full polling", async (context) => {
  let cable,
    tick,
    version,
    status = 204,
    reloads = 0,
    checks = 0;
  const consumer = {
    subscriptions: {
      create(_, callbacks) {
        cable = callbacks;
      },
    },
    disconnect() {},
  };
  const Controller = Chat(class {}, () => consumer);
  const chat = new Controller();
  const previous = globalThis.document;
  globalThis.document = { hidden: false };
  context.after(() => {
    globalThis.document = previous;
  });
  context.mock.method(globalThis, "setInterval", (callback, delay) => {
    assert.equal(delay, 5000);
    tick = callback;
  });
  context.mock.method(globalThis, "fetch", async (_, options) => {
    checks++;
    assert.equal(options.headers["X-Chat-Version"], "settled");
    return { status, ok: status < 300 };
  });
  chat.hasFrameTarget = true;
  chat.statusTarget = {};
  chat.frameTarget = {
    src: "/snapshot",
    contains: () => false,
    querySelectorAll: () => [],
    querySelector: () => ({ dataset: { chatVersion: version } }),
    reload() {
      reloads++;
    },
    replaceChildren() {
      version = null;
    },
  };
  chat.connect();
  await tick();
  assert.equal(reloads, 1);
  chat.loaded();
  cable.connected();
  chat.loaded();
  await tick();
  assert.equal(reloads, 3);
  chat.loaded();
  version = "settled";
  await tick();
  assert.equal(checks, 1);
  assert.equal(reloads, 3);
  status = 200;
  await tick();
  assert.equal(reloads, 4);
  cable.disconnected({ willAttemptReconnect: true });
  version = "settled";
  await tick();
  assert.equal(reloads, 5);
  chat.loaded();
  cable.connected();
  chat.loaded();
  status = 401;
  await tick();
  assert.equal(chat.accessDenied, true);
  await tick();
  assert.equal(checks, 3);
  assert.equal(reloads, 6);
});
