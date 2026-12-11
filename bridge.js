(() => {
  'use strict';
  // The cabinet exposes the top 2160 x 1675 pixels of the portrait display.
  // The original artwork includes 30 extra pixels on each vertical edge.
  const style = document.createElement('style');
  style.textContent = `
    body { overflow: hidden; }
    #pixi-container {
      position: absolute !important; top: 0 !important; left: 0 !important;
      width: 2160px !important; height: 1675px !important; overflow: hidden !important;
      transform-origin: 0 0; transform: scale(var(--arcade-scale));
    }
    #pixi-container > canvas {
      width: 2160px !important; height: 1735px !important;
      top: -30px !important; left: 0 !important;
    }
    #arcade-return {
      position: fixed; z-index: 2147483647; pointer-events: none;
      top: 0; left: 0; transform-origin: 0 0; transform: scale(var(--arcade-scale));
      width: 2160px; display: flex; justify-content: center; padding-top: 82px;
    }
    #arcade-return[hidden] { display: none; }
    #arcade-return > div {
      background: #111e; color: white; padding: 26px 46px; border-radius: 20px;
      font: 500 42px/1.3 'OpenAI Sans', system-ui, sans-serif;
    }
    #arcade-return i {
      display: block; margin-top: 16px; height: 9px; background: #80f3b6;
      transform-origin: left; border-radius: 8px;
    }`;
  document.head.append(style);
  function resize() {
    const scale = Math.min(1 / devicePixelRatio, innerWidth / 2160, innerHeight / 1675);
    document.documentElement.style.setProperty('--arcade-scale', String(scale));
  }
  resize();
  addEventListener('resize', resize);

  const notice = document.createElement('div');
  notice.id = 'arcade-return';
  notice.hidden = true;
  notice.innerHTML = '<div>Hold to return to arcade<i></i></div>';
  const bar = notice.querySelector('i');
  addEventListener('DOMContentLoaded', () => document.body.append(notice));

  let escape = false, started = null, leaving = false;
  function reset() {
    escape = false;
    started = null;
    notice.hidden = true;
  }
  addEventListener('blur', reset);
  document.addEventListener('visibilitychange', reset);
  for (const type of ['keydown', 'keyup']) {
    addEventListener(type, event => {
      if (event.code === 'Escape') escape = type === 'keydown';
    }, true);
  }

  function poll(now) {
    requestAnimationFrame(poll);
    if (leaving || document.hidden) return;
    const both = Array.from(navigator.getGamepads()).some(pad =>
      pad && pad.buttons[0]?.pressed && pad.buttons[1]?.pressed);
    if (!escape && !both) return reset();
    if (started === null) started = now;
    const progress = Math.min(1, (now - started) / 2000);
    notice.hidden = false;
    bar.style.transform = 'scaleX(' + progress + ')';
    if (progress < 1) return;
    leaving = true;
    fetch('__RETURN_PATH__', { method: 'POST', mode: 'same-origin', keepalive: true })
      .then(response => { if (!response.ok) throw new Error(); })
      .catch(() => { reset(); leaving = false; });
  }
  requestAnimationFrame(poll);
})();
