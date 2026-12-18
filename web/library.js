// The SDK is served by the portal. Godot starts in the same frame, without a worker.
window.Library = (() => {
  const el = id => document.getElementById(id);
  const canvas = el('canvas');
  const dialog = el('exchange');
  let sdk, onPause, onCode;
  let ready = false, inGame = false, playing = false;
  const blockers = new Set();

  function gameplay() {
    const next = ready && inGame && !blockers.size;
    if (playing === next) return;
    playing = next;
    if (playing) sdk.features.GameplayAPI?.start();
    else sdk.features.GameplayAPI?.stop();
  }

  function block(reason, enabled) {
    const wasPaused = blockers.size > 0;
    if (enabled) blockers.add(reason);
    else blockers.delete(reason);
    if (wasPaused !== Boolean(blockers.size)) onPause?.(Boolean(blockers.size));
    gameplay();
  }

  function resize() {
    const rect = canvas.getBoundingClientRect();
    // Render at physical pixel density, capped at about 3 MP for mobile GPUs.
    const scale = Math.min(window.devicePixelRatio || 1, 1440 / rect.width, 2560 / rect.height);
    const w = Math.round(rect.width * scale), h = Math.round(rect.height * scale);
    if (w && h && (canvas.width !== w || canvas.height !== h)) {
      canvas.width = w;
      canvas.height = h;
    }
  }

  const namespace = 'mezhdu-polok:';
  function failure(error) {
    console.error(error);
    el('message').textContent = 'Не удалось открыть библиотеку. Проверьте соединение и обновите игру.';
    el('progress').hidden = true;
    el('retry').hidden = false;
    el('loading').hidden = false;
  }

  function manualPause(paused) {
    el('break').hidden = !paused;
    block('manual', paused);
    (paused ? el('resume') : canvas).focus();
  }

  function exchange(label, text, photo) {
    const code = el('code');
    el('label').textContent = label;
    el('photo').hidden = !photo;
    if (photo) el('photo').src = 'data:image/png;base64,' + photo;
    code.style.display = photo ? 'none' : 'block';
    code.readOnly = Boolean(text);
    code.value = text;
    code.placeholder = 'Вставьте код сюда';
    el('submit').hidden = Boolean(photo);
    el('submit').textContent = text ? 'Скопировать' : 'Принять';
    dialog.returnValue = '';
    block('dialog', true);
    dialog.showModal();
    if (!photo) {
      code.focus();
      if (text) code.select();
    }
  }
  el('submit').onclick = async event => {
    const code = el('code');
    if (!code.readOnly) return;
    event.preventDefault();
    code.select();
    try {
      await navigator.clipboard.writeText(code.value);
      el('submit').textContent = 'Скопировано';
    } catch {
      el('label').textContent = 'Скопируйте выделенный код вручную';
    }
  };
  dialog.onclose = () => {
    const code = el('code');
    const value = code.value;
    code.value = '';
    el('photo').removeAttribute('src');
    canvas.focus();
    block('dialog', false);
    if (dialog.returnValue === 'ok' && !code.readOnly) onCode(value);
  };

  return {
    async start(config) {
      el('retry').onclick = () => location.reload();
      el('pause').onclick = () => manualPause(true);
      el('resume').onclick = () => manualPause(false);
      document.addEventListener('contextmenu', e => {
        if (e.target !== el('code') && !e.target.matches('input,textarea')) e.preventDefault();
      });
      document.addEventListener('visibilitychange', () => block('hidden', document.hidden));
      block('hidden', document.hidden);
      window.addEventListener('pagehide', () => block('page', true));
      window.addEventListener('pageshow', () => block('page', false));
      window.addEventListener('blur', () => block('blur', true));
      window.addEventListener('focus', () => block('blur', false));
      resize();
      new ResizeObserver(resize).observe(canvas);
      // The pixel density can change independently of the CSS dimensions.
      window.addEventListener('resize', resize);
      try {
        sdk = await YaGames.init();
        sdk.on('game_api_pause', () => block('sdk', true));
        sdk.on('game_api_resume', () => block('sdk', false));
        // Only Russian is shipped and declared in the console.
        const lang = sdk.environment.i18n.lang;
        const locale = ['ru'].includes(lang) ? lang : 'ru';
        document.documentElement.lang = locale;
        const engine = new Engine(config);
        await engine.startGame({
          canvas, locale, virtualKeyboard: true,
          onProgress(current, total) {
            if (total > 0) {
              el('progress').max = total;
              el('progress').value = current;
              if (current === total) el('message').textContent = 'Расставляем книги…';
            }
          }
        });
      } catch (error) {
        failure(error);
      }
    },
    connectGame(pause, code) {
      onPause = pause;
      onCode = code;
      onPause(Boolean(blockers.size));
    },
    firstFrame() {
      if (ready) return;
      ready = true;
      el('loading').hidden = true;
      document.body.classList.add('ready');
      sdk.features.LoadingAPI.ready();
      gameplay();
    },
    update(active, season, week, day, issued, volumes, title, tip) {
      inGame = active;
      el('season').textContent = season;
      el('date').textContent = 'Неделя ' + week + ' · День ' + day;
      el('stamps').textContent = '★'.repeat(issued) + '☆'.repeat(3 - issued);
      el('books').textContent = 'Томов в каталоге · ' + volumes;
      el('topic').textContent = title;
      el('tip').textContent = tip;
      gameplay();
    },
    // Synchronous mirror covers reloads before Godot has flushed IndexedDB.
    read(key) {
      try { return localStorage.getItem(namespace + key) || ''; }
      catch { return ''; }
    },
    write(key, data) {
      try { localStorage.setItem(namespace + key, data); return true; }
      catch {
        // Do not roll back a newer IndexedDB save if this write hit the quota.
        try { localStorage.removeItem(namespace + key); } catch {}
        return false;
      }
    },
    codes(label, text) { exchange(label, text, ''); },
    picture(data) { exchange('Между полок', '', data); }
  };
})();
