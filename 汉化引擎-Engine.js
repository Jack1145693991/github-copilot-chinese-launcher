/* =============================================================================
 *
 *  中文：本文件由启动器注入到 Copilot 界面内运行，不需要手动打开。
 *  English: This file is injected into the Copilot UI by the launcher; do not open it manually.
 *
 *  中文：翻译规则只做「整句/整词精确替换」，不翻译聊天内容与第三方插件名称。
 *  English: Only exact whole-text matches are translated; chats and third-party names stay untouched.
 * ============================================================================= */
(function () {
  'use strict';

  // 中文：词典由启动器通过 window.__ZH_DICT__ 传入。
  // English: The dictionary arrives through window.__ZH_DICT__.
  var DICT = window.__ZH_DICT__ || { exact: {} };

  // 中文：需要翻译的属性（占位提示、无障碍标签、悬浮提示）。
  // English: Attributes worth translating (placeholder, aria-label, tooltip).
  var ATTRS = ['placeholder', 'aria-label', 'title', 'aria-description', 'alt'];

  // 中文：这些标签内的文字永不翻译，避免破坏代码区和输入框。
  // English: Never translate inside these tags to protect code blocks and inputs.
  var SKIP_TAGS = /^(SCRIPT|STYLE|NOSCRIPT|TEXTAREA|INPUT|CODE|PRE|KBD|SVG|PATH)$/i;
  var SKIP_SEL = '[data-zh-skip="1"],[contenteditable="true"],[class*="monaco"],[class*="shiki"],[class*="prism"]';

  var stats = { translated: 0, missing: 0 };

  function core(s) {
    return String(s).replace(/^\s+|\s+$/g, '');
  }

  // 中文：翻译单段文字；翻不出就返回 null，保持原文，绝不猜测。
  // English: Translate one string; return null when unknown so the original text is kept.
  function translate(src) {
    var raw = String(src);
    var lead = raw.match(/^\s*/)[0];
    var tail = raw.match(/\s*$/)[0];
    var s = core(raw);
    if (!s) return null;

    if (Object.prototype.hasOwnProperty.call(MAP, s)) {
      return lead + MAP[s] + tail;
    }

    // 中文：结尾是省略号时，去掉后再匹配一次。
    // English: Retry once after stripping a trailing ellipsis.
    var trimmed = s.replace(/(\.\.\.|…)$/, '').replace(/\s+$/, '');
    if (trimmed !== s && Object.prototype.hasOwnProperty.call(MAP, trimmed)) {
      return lead + MAP[trimmed] + tail;
    }

    // 中文：动态文案（带数字、用户名等）走正则规则。
    // English: Dynamic strings (numbers, user names) use regex rules.
    for (var i = 0; i < RE.length; i++) {
      var m;
      try { m = s.match(new RegExp(RE[i][0])); } catch (e) { continue; }
      if (m) {
        return lead + RE[i][1].replace(/\$(\d)/g, function (_, d) { return m[Number(d)] || ''; }) + tail;
      }
    }

    // 中文：记下没翻到的短句，方便以后补词典（不影响界面）。
    // English: Remember short untranslated strings so the dictionary can grow later.
    if (enabled && s.length >= 2 && s.length <= 80 && /[A-Za-z]/.test(s) &&
        /^[\x20-\x7E\u2018\u2019\u201C\u201D\u2013\u2014\u2026\u00B7]+$/.test(s)) {
      missing[s] = (missing[s] || 0) + 1;
      stats.missing = Object.keys(missing).length;
    }
    return null;
  }

  function shouldSkip(el) {
    if (!el || !el.tagName) return true;
    if (SKIP_TAGS.test(el.tagName)) return true;
    try { if (el.closest(SKIP_SEL)) return true; } catch (e) {}
    return false;
  }

  // 中文：输入框本身不翻文字，但它的 placeholder / aria-label 可以翻。
  // English: Inputs keep their text, yet their placeholder/aria-label may be translated.
  var ATTR_SKIP_TAGS = /^(SCRIPT|STYLE|NOSCRIPT|CODE|PRE|KBD|SVG|PATH)$/i;
  function attrAllowed(el) {
    if (!el || !el.tagName) return false;
    if (ATTR_SKIP_TAGS.test(el.tagName)) return false;
    try {
      if (el.closest('[data-zh-skip="1"],[class*="monaco"],[class*="shiki"],[class*="prism"]')) return false;
    } catch (e) {}
    return true;
  }

  function applyText(node) {
    if (!node || node.nodeType !== 3) return;
    var val = node.nodeValue;
    if (!val || !core(val)) return;
    var zh = translate(val);
    if (zh === null || zh === val) return;
    node.__zhZh = zh;
    stats.translated++;
    node.nodeValue = zh;
  }

  function applyAttr(el, name) {
    var val = el.getAttribute(name);
    if (!val || !core(val)) return;
    if (el.__zhAttr && el.__zhAttr[name] === val) return;
    var zh = translate(val);
    if (zh === null || zh === val) return;
    el.__zhAttr = el.__zhAttr || {};
    if (!el.__zhAttrOrig) el.__zhAttrOrig = {};
    if (el.__zhAttrOrig[name] === undefined) el.__zhAttrOrig[name] = val;
    el.__zhAttr[name] = zh;
    stats.translated++;
    el.setAttribute(name, zh);
  }

  // 中文：遍历一个节点下的全部文字与属性。
  // English: Walk all text nodes and attributes under one node.
  function walk(root) {
    if (!root) return;
    if (root.nodeType === 3) {
      if (!shouldSkip(root.parentElement)) applyText(root);
      return;
    }
    if (root.nodeType !== 1 && root.nodeType !== 9) return;

    var el = root.nodeType === 1 ? root : null;
    if (el && attrAllowed(el)) {
      for (var i = 0; i < ATTRS.length; i++) {
        if (el.hasAttribute && el.hasAttribute(ATTRS[i])) applyAttr(el, ATTRS[i]);
      }
    }

    var walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT, null, false);
    var nodes = [];
    var n;
    while ((n = walker.nextNode())) nodes.push(n);
    for (var k = 0; k < nodes.length; k++) {
      var t = nodes[k];
      if (shouldSkip(t.parentElement)) continue;
      applyText(t);
    }

    var all = root.querySelectorAll ? root.querySelectorAll('*') : [];
    for (var j = 0; j < all.length; j++) {
      var node = all[j];
      if (!attrAllowed(node)) continue;
      for (var a = 0; a < ATTRS.length; a++) {
        if (node.hasAttribute(ATTRS[a])) applyAttr(node, ATTRS[a]);
      }
    }
  }

  function refresh() {
    if (!enabled) return;
    walk(document.body);
    walk(document.documentElement);
  }

  // 中文：合并 220ms 内的多次界面变化，避免频繁整页扫描。
  // English: Coalesce UI changes within 220ms to avoid full-page rescans.
  function schedule(roots) {
    if (!enabled) return;
    if (timer) clearTimeout(timer);
    timer = setTimeout(function () {
      timer = null;
      if (roots && roots.length) {
        for (var i = 0; i < roots.length; i++) walk(roots[i]);
      } else {
        refresh();
      }
    }, 220);
  }

  // 中文：监听界面重绘，新增或改动的文字自动补译。
  // English: Watch re-renders and translate newly added or changed text.
  function startObserver() {
    if (observer) observer.disconnect();
    observer = new MutationObserver(function (records) {
      if (!enabled) return;
      var roots = [];
      for (var i = 0; i < records.length; i++) {
        var r = records[i];
        if (r.type === 'characterData') roots.push(r.target.parentElement || r.target);
        else if (r.addedNodes && r.addedNodes.length) {
          for (var j = 0; j < r.addedNodes.length; j++) roots.push(r.addedNodes[j]);
        } else if (r.type === 'attributes') roots.push(r.target);
      }
      schedule(roots.length && roots.length < 40 ? roots : null);
    });
    observer.observe(document.documentElement, {
      subtree: true, childList: true, characterData: true,
      attributes: true, attributeFilter: ATTRS
    });
  }

  // 中文：恢复所有原文，用于 Ctrl+Alt+Z 切回英文。
  // English: Restore every original string, used by the Ctrl+Alt+Z switch.
  function restoreAll() {
    var walker = document.createTreeWalker(document.documentElement, NodeFilter.SHOW_TEXT, null, false);
    var n;
    while ((n = walker.nextNode())) {
      if (n.__zhOrig !== undefined && n.nodeValue === n.__zhZh) {
        n.nodeValue = n.__zhOrig;
      }
      n.__zhZh = undefined;
    }
    var els = document.querySelectorAll('*');
    for (var i = 0; i < els.length; i++) {
      var e = els[i];
      if (!e.__zhAttrOrig) continue;
      for (var k in e.__zhAttrOrig) {
        if (e.__zhAttr && e.__zhAttr[k] === e.getAttribute(k)) {
          e.setAttribute(k, e.__zhAttrOrig[k]);
        }
      }
    }
  }

  // 中文：对外接口，启动器用它检查存活并强制刷新。
  // English: Public API used by the launcher to check liveness and refresh.
  window.__zhCN = {
    version: 3,
    state: function () { return enabled ? 'zh' : 'en'; },
    enable: function () { if (!enabled) { enabled = true; refresh(); } return true; },
    disable: function () { if (enabled) { restoreAll(); enabled = false; } return false; },
    refresh: refresh,
    toggle: function () {
      if (enabled) { restoreAll(); enabled = false; return false; }
      enabled = true; refresh(); return true;
    },
    stats: function () { return { translated: stats.translated, missing: stats.missing }; },
    missingList: function () { return Object.keys(missing).sort(); }
  };

  // 中文：重复注入时先清掉旧的监听与定时器，避免叠加。
  // English: On re-injection, drop the old watcher and timer to avoid stacking.
  if (window.__zhObserver) { try { window.__zhObserver.disconnect(); } catch (e) {} }
  if (window.__zhTimer) { try { clearInterval(window.__zhTimer); } catch (e) {} }

  // 中文：Ctrl+Alt+Z 一键切换中文 / 原版英文。
  // English: Ctrl+Alt+Z toggles Chinese / original English UI.
  if (!window.__zhHotkeyBound) {
    window.__zhHotkeyBound = true;
    window.addEventListener('keydown', function (e) {
      if (e.ctrlKey && e.altKey && (e.key === 'z' || e.key === 'Z' || e.code === 'KeyZ')) {
        e.preventDefault();
        window.__zhCN.toggle();
      }
    }, true);
  }

  startObserver();
  window.__zhObserver = observer;
  refresh();
  setTimeout(refresh, 600);
  setTimeout(refresh, 1800);

  // 中文：兜底自愈，界面重绘后最多 3 秒补齐中文。
  // English: Safety net - the UI becomes fully Chinese within 3 seconds after any repaint.
  window.__zhTimer = setInterval(function () { if (enabled && !document.hidden) refresh(); }, 3000);
  window.addEventListener('focus', function () { if (enabled) refresh(); });
  document.addEventListener('visibilitychange', function () { if (enabled && !document.hidden) refresh(); });

  return 'zh-cn-injected';
})();
