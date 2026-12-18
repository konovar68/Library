async function cacheGame() {
  if (!navigator.serviceWorker) return false;
  const workers = navigator.serviceWorker;
  const script = new URL('sw.js', location.href).href;
  if (workers.controller?.scriptURL === script) return true;
  const registration = await workers.register(script, { updateViaCache: 'none' });
  const worker = registration.installing || registration.waiting || registration.active;
  if (!worker) return false;
  return new Promise(resolve => {
    function check() {
      if (worker.state === 'redundant' || workers.controller?.scriptURL === script) {
        clearTimeout(timer);
        worker.removeEventListener('statechange', check);
        workers.removeEventListener('controllerchange', check);
        resolve(workers.controller?.scriptURL === script);
      }
    }
    const timer = setTimeout(() => {
      worker.removeEventListener('statechange', check);
      workers.removeEventListener('controllerchange', check);
      resolve(false);
    }, 120000);
    worker.addEventListener('statechange', check);
    workers.addEventListener('controllerchange', check);
    check();
  });
}

function installGame(config) {
  const intro = document.getElementById('intro');
  const loading = document.getElementById('loading');
  const message = document.getElementById('message');
  async function play() {
    intro.hidden = true;
    loading.hidden = false;
    message.textContent = 'Готовим игру для запуска без сети…';
    const cached = await cacheGame().catch(() => false);
    message.textContent = cached ? 'Открываем библиотеку…' : 'Запускаем игру через интернет…';
    await Library.start(config, false);
  }
  if (navigator.standalone || matchMedia('(display-mode: standalone)').matches) {
    play();
  } else {
    document.getElementById('play').addEventListener('click', play, {once: true});
  }
}
