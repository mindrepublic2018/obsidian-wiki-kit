// obsidian-wiki-kit — ~/.claude/settings.json 에 훅을 넣거나 빼는 스크립트 (macOS JXA)
// 실행: SETTINGS=... SESSION_CMD=... PROMPT_CMD=... MODE=install|uninstall osascript -l JavaScript settings-merge.js
// 다른 훅·설정은 그대로 두고, 이 키트가 넣은 항목("obsidian-wiki/hooks"가 든 명령)만 다룬다.
ObjC.import('Foundation');
ObjC.import('stdlib');

function env(name) {
  const v = $.NSProcessInfo.processInfo.environment.objectForKey(name);
  return v.isNil() ? '' : ObjC.unwrap(v);
}

function run() {
  const path = env('SETTINGS');
  const mode = env('MODE') || 'install';
  const fm = $.NSFileManager.defaultManager;
  let settings = {};
  if (fm.fileExistsAtPath(path)) {
    const raw = ObjC.unwrap($.NSString.stringWithContentsOfFileEncodingError(path, $.NSUTF8StringEncoding, null));
    if (raw && raw.trim()) settings = JSON.parse(raw);
  }
  const isKit = (entry) => (entry.hooks || []).some((h) => String(h.command || '').indexOf('obsidian-wiki/hooks') >= 0);
  settings.hooks = settings.hooks || {};
  const targets = { SessionStart: env('SESSION_CMD'), UserPromptSubmit: env('PROMPT_CMD') };
  Object.keys(targets).forEach((event) => {
    const kept = (settings.hooks[event] || []).filter((e) => !isKit(e));
    if (mode === 'install') kept.push({ hooks: [{ type: 'command', command: targets[event], timeout: 10 }] });
    if (kept.length) settings.hooks[event] = kept; else delete settings.hooks[event];
  });
  if (!Object.keys(settings.hooks).length) delete settings.hooks;
  const out = $(JSON.stringify(settings, null, 2) + '\n');
  const ok = out.writeToFileAtomicallyEncodingError(path, true, $.NSUTF8StringEncoding, null);
  if (!ok) throw new Error('settings.json 쓰기 실패: ' + path);
  return 'ok';
}
