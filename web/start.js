// Starts the game, in one tab at a time: two open tabs would overwrite each
// other's saved game.
(() => {
  const text = document.getElementById('start-text');

  function addScript(src) {
    return new Promise((resolve, reject) => {
      const script = document.createElement('script');
      script.src = src;
      script.onload = resolve;
      script.onerror = () => reject(new Error(`Could not load ${src}`));
      document.body.append(script);
    });
  }

  async function start() {
    window.addEventListener(
      'flutter-first-frame',
      () => document.getElementById('start').remove(),
      { once: true },
    );
    // The game also works without its sounds.
    await addScript('assets/packages/flutter_soloud/web/init_soloud.js')
      .catch(console.warn);
    try {
      await addScript('flutter_bootstrap.js');
    } catch (error) {
      console.error(error);
      text.textContent =
        'The game could not be loaded. Check your connection and reload.';
    }
  }

  if (!navigator.locks) {
    start();
    return;
  }
  const waiting = setTimeout(() => {
    text.textContent =
      'The game is already open in another tab. Close that tab to play here.';
  }, 1000);
  // The lock is held until this tab closes, then the next tab gets it.
  navigator.locks.request('tap-to-freedom', () => {
    clearTimeout(waiting);
    text.textContent = 'Loading Tap to Freedom…';
    start();
    return new Promise(() => {});
  });
})();
