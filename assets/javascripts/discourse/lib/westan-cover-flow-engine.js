/**
 * Cover Flow · Louis Studios · https://studios.lou15.com/c/cover-flow
 * Licensed to device (no account) · License LS-T6RQ-MQEA · 2026-12-04
 * License: personal use only (free coins). Your own non-commercial projects; no client or paid work.
 * No sharing, redistribution or resale, and no use in kits, templates, libraries or AI training data.
 * Every copy is traceable to its license. Terms: https://studios.lou15.com/license
 *
 * Vanilla DOM/Canvas engine adapted for Discourse Glimmer.
 */

const DEFAULT_FONT =
  'var(--font-family, "Area", -apple-system, BlinkMacSystemFont, system-ui, sans-serif)';

const STAGE_RATIO = 2.1807;
const CARD = 0.8745;
const STAGE_CORNER = 0.1602;
const STAGE_CORNER_N = 2.65;
const CORNER_C = 0.0573;
const CORNER_C_N = 2.5;
const CORNER_S = 0.115;
const CORNER_S_N = 1.9;
const SHIFT = 0.011;
const PERSP = 2.5;
const SLOPE = 0.366;
const THETA = Math.atan(2 * PERSP * SLOPE);
const LEFT = { h: 0.48065, edges: [0.27594, 0.64944, 0.97468, 1.27] };
const RIGHT = { h: 0.46949, edges: [0.3315, 0.6386, 0.91841, 1.2] };
const FADE_FROM = 0.3428;
const FADE_TO = 0.9813;
const FLOOR = [
  [40, 0],
  [44, 3],
  [52, 13],
  [61, 43],
  [69, 63],
  [78, 77],
  [87, 92],
  [90, 100],
];
const EDGE = [
  [0, 100],
  [1.3, 88],
  [2.29, 76],
  [3.27, 60],
  [4.26, 40],
  [5.24, 16],
  [6.06, 0],
];
const TITLE = { size: 0.067, base: 0.8685 };
const SUB = { size: 0.0407, base: 0.9288 };

const LEAD = 14;
const SPRING = 13;
const DAMP = 0.78;
const RING_CIRCUMFERENCE = Number((2 * Math.PI * 16).toFixed(2));

const clamp = (v, a, b) => Math.min(b, Math.max(a, v));
const lerp = (a, b, t) => a + (b - a) * t;
const smooth = (a, b, v) => {
  const t = clamp((v - a) / (b - a), 0, 1);
  return t * t * (3 - 2 * t);
};
const mod = (v, n) => ((v % n) + n) % n;
const ease = (u) => u * u * (3 - 2 * u);

function squircle(w, h, a, n, ox = 0, oy = 0, seg = 18) {
  const r = Math.max(0, Math.min(a, w / 2, h / 2));
  const e = 2 / n;
  const pts = [];
  const put = (x, y) => pts.push(`${(x + ox).toFixed(2)} ${(y + oy).toFixed(2)}`);
  const corners = [
    (c, s) => [r - r * c, r - r * s],
    (c, s) => [w - r + r * s, r - r * c],
    (c, s) => [w - r + r * c, h - r + r * s],
    (c, s) => [r - r * s, h - r + r * c],
  ];
  for (const f of corners) {
    for (let i = 0; i <= seg; i++) {
      const t = (i / seg) * (Math.PI / 2);
      const [x, y] = f(Math.pow(Math.cos(t), e), Math.pow(Math.sin(t), e));
      put(x, y);
    }
  }
  return `M ${pts.join(" L ")} Z`;
}

function monotone(ys) {
  const n = ys.length;
  const d = [];
  for (let i = 0; i < n - 1; i++) {
    d.push(ys[i + 1] - ys[i]);
  }
  const m = [d[0]];
  for (let i = 1; i < n - 1; i++) {
    m.push(d[i - 1] * d[i] <= 0 ? 0 : (d[i - 1] + d[i]) / 2);
  }
  m.push(d[n - 2]);
  for (let i = 0; i < n - 1; i++) {
    if (d[i] === 0) {
      m[i] = 0;
      m[i + 1] = 0;
      continue;
    }
    const a = m[i] / d[i];
    const b = m[i + 1] / d[i];
    const s = a * a + b * b;
    if (s > 9) {
      const t = 3 / Math.sqrt(s);
      m[i] = t * a * d[i];
      m[i + 1] = t * b * d[i];
    }
  }
  return (u) => {
    const x = u - 1;
    if (x >= n - 1) {
      return ys[n - 1] + m[n - 1] * (x - (n - 1));
    }
    const i = Math.max(0, Math.floor(x));
    const t = x - i;
    const t2 = t * t;
    const t3 = t2 * t;
    return (
      (2 * t3 - 3 * t2 + 1) * ys[i] +
      (t3 - 2 * t2 + t) * m[i] +
      (-2 * t3 + 3 * t2) * ys[i + 1] +
      (t3 - t2) * m[i + 1]
    );
  };
}

function buildSide(spec, free) {
  const sin = Math.sin(THETA);
  const cos = Math.cos(THETA);
  const fo = PERSP / (PERSP - 0.5 * sin);
  const k = (2 * spec.h) / fo;
  const wo = spec.h * cos;
  const slots = spec.edges.map((e) => 0.5 + e * free - wo);
  const outer = monotone(slots);
  const x1 = slots[0];
  const m1 = outer(1.001) - outer(1) > 0 ? (outer(1.001) - outer(1)) / 0.001 : 0;
  const m0 = 2.1 * x1;
  return {
    h: spec.h,
    k,
    x: (u) => {
      if (u >= 1) {
        return outer(u);
      }
      const t = u;
      const t2 = t * t;
      const t3 = t2 * t;
      return (t3 - 2 * t2 + t) * m0 + (-2 * t3 + 3 * t2) * x1 + (t3 - t2) * m1;
    },
  };
}

function integrate(m, target, h) {
  const a1 = -LEAD * LEAD * (m.aim - target) - 2 * LEAD * m.aimVel;
  m.aimVel += a1 * h;
  m.aim += m.aimVel * h;
  const a2 = -SPRING * SPRING * (m.pos - m.aim) - 2 * DAMP * SPRING * m.vel;
  m.vel += a2 * h;
  m.pos += m.vel * h;
}

function computeLayout(W, H) {
  const padX = 0;
  const padY = 0;
  const availW = Math.max(40, W - 2 * padX);
  const availH = Math.max(40, H - 2 * padY);
  const ratio = lerp(1.35, STAGE_RATIO, smooth(340, 620, availW));
  let sw = availW;
  let sh = sw / ratio;
  if (sh > availH) {
    sh = availH;
    sw = Math.min(availW, sh * ratio);
  }
  sw = Math.round(sw);
  sh = Math.round(sh);
  const sx = Math.round((W - sw) / 2);
  const sy = Math.round((H - sh) / 2);
  const S = sh * CARD;
  const cx = sw / 2 + SHIFT * S;
  const cy = sh / 2;
  const free = Math.max(0, (sw / 2 - S / 2) / S);
  return {
    W,
    H,
    sx,
    sy,
    sw,
    sh,
    S,
    cx,
    cy,
    free,
    left: buildSide(LEFT, free),
    right: buildSide(RIGHT, free),
  };
}

function pose(L, o, swayDeg) {
  const side = o < 0 ? L.left : L.right;
  const sgn = o < 0 ? -1 : 1;
  const u = Math.abs(o);
  const e = u >= 1 ? 1 : ease(u);
  const theta = THETA * e + ((swayDeg * Math.PI) / 180) * e;
  const h = 0.5 + (side.h - 0.5) * e;
  const sin = Math.sin(theta);
  const fo = PERSP / (PERSP - 0.5 * sin);
  const k = (2 * h) / fo;
  const x = sgn * side.x(u);
  return { u, sgn, theta, k, x, e, fo };
}

function drawGlow(src, w, h, out) {
  if (!w || !h) {
    return;
  }
  try {
    const s = Math.min(w, h);
    const mid = document.createElement("canvas");
    mid.width = mid.height = 80;
    const m = mid.getContext("2d");
    const tiny = document.createElement("canvas");
    tiny.width = tiny.height = 20;
    const t = tiny.getContext("2d");
    const o = out.getContext("2d");
    if (!m || !t || !o) {
      return;
    }
    m.imageSmoothingQuality = "high";
    m.drawImage(src, (w - s) / 2, (h - s) / 2, s, s, 0, 0, 80, 80);
    t.imageSmoothingQuality = "high";
    t.drawImage(mid, 0, 0, 20, 20);
    out.width = out.height = 64;
    o.imageSmoothingQuality = "high";
    if ("filter" in o) {
      o.filter = "saturate(1.7)";
    }
    o.drawImage(tiny, 0, 0, 64, 64);
    if ("filter" in o) {
      o.filter = "none";
    }
    o.fillStyle = "rgba(0, 0, 0, 0.88)";
    o.fillRect(0, 0, 64, 64);
  } catch {
    // Ignore cross-origin canvas errors gracefully.
  }
}

function drawFallbackCover(canvas, title) {
  const size = 256;
  canvas.width = size;
  canvas.height = size;
  const ctx = canvas.getContext("2d");
  if (!ctx) {
    return;
  }
  const grad = ctx.createLinearGradient(0, 0, size, size);
  grad.addColorStop(0, "#4c1d95");
  grad.addColorStop(0.55, "#7c3aed");
  grad.addColorStop(1, "#1e1b4b");
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, size, size);
  ctx.fillStyle = "rgba(255,255,255,0.22)";
  ctx.font = `800 96px ${DEFAULT_FONT}`;
  ctx.textAlign = "center";
  ctx.textBaseline = "middle";
  ctx.fillText((title || "W").slice(0, 1).toUpperCase(), size / 2, size / 2);
}

function scoreTone(score) {
  const n = Number(score);
  if (n >= 70) {
    return "high";
  }
  if (n >= 50) {
    return "mid";
  }
  return "low";
}

function buildScoreBadge(score) {
  const n = Math.round(Number(score || 0));
  if (!Number.isFinite(n) || n <= 0) {
    return null;
  }
  const tone = scoreTone(n);
  const pct = clamp(n, 0, 100);
  const dashOffset = Number((RING_CIRCUMFERENCE * (1 - pct / 100)).toFixed(2));
  const el = document.createElement("span");
  el.className = `wc-score-ring is-${tone} wc-cf-score-ring`;
  el.setAttribute("aria-label", `Nota ${n}`);
  el.innerHTML = `<svg viewBox="0 0 40 40" aria-hidden="true"><circle class="wc-score-ring__track" cx="20" cy="20" r="16" /><circle class="wc-score-ring__arc" cx="20" cy="20" r="16" stroke="url(#wc-ring-${tone})" stroke-dasharray="${RING_CIRCUMFERENCE}" stroke-dashoffset="${dashOffset}" /></svg><span class="wc-score-ring__val">${n}</span>`;
  return el;
}

export function mountCoverFlow(root, options) {
  const items = Array.isArray(options?.items) ? options.items : [];
  const n = items.length;
  if (!root || !n) {
    return () => {};
  }

  const stageColor = options.stageColor || "transparent";
  const isTransparentStage = stageColor === "transparent";
  const accent = options.accent || "#a12fe2";
  const captionColor = options.captionColor || "#ffffff";
  const loop = options.loop !== undefined ? Boolean(options.loop) : n >= 5;
  const sway = options.sway !== undefined ? options.sway : 1;
  const font =
    options.font ||
    (typeof getComputedStyle === "function"
      ? getComputedStyle(root).fontFamily || DEFAULT_FONT
      : DEFAULT_FONT);
  const onSelect = options.onSelect;
  const onIndexChange = options.onIndexChange;

  const start = loop
    ? mod(Math.min(3, Math.floor(n / 2)), n)
    : clamp(Math.floor(n / 2), 0, n - 1);

  const st = {
    pos: start,
    vel: 0,
    aim: start,
    aimVel: 0,
    target: start,
    emitted: start,
    dragging: false,
    moved: false,
    startX: 0,
    startPos: 0,
    downCard: -1,
    samples: [],
    wheelAt: 0,
    wheelAcc: 0,
    wheelStep: 0,
    wheelLast: 0,
    wheelTimer: null,
    hover: false,
    focus: false,
    visible: true,
    hidden: false,
    reduced: false,
    raf: 0,
    last: 0,
    t0: performance.now(),
    layout: null,
    clipCache: [],
  };

  root.innerHTML = "";
  root.setAttribute("role", "region");
  root.setAttribute("aria-roledescription", "carousel");
  root.setAttribute("aria-label", options.ariaLabel || "Avaliados recentemente");
  root.tabIndex = 0;

  const focusSvg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
  focusSvg.setAttribute("aria-hidden", "true");
  focusSvg.style.cssText =
    "position:absolute;pointer-events:none;opacity:0;transition:opacity 160ms ease;z-index:5;";
  const focusPath = document.createElementNS("http://www.w3.org/2000/svg", "path");
  focusPath.setAttribute("fill", "none");
  focusPath.setAttribute("stroke", accent);
  focusPath.setAttribute("stroke-width", "2.5");
  focusSvg.appendChild(focusPath);
  root.appendChild(focusSvg);

  const stage = document.createElement("div");
  stage.className = "wc-cf-stage";
  stage.style.cssText = `position:absolute;background:${stageColor};touch-action:pan-y;user-select:none;-webkit-user-select:none;cursor:grab;isolation:isolate;overflow:visible;`;
  root.appendChild(stage);

  // Backdrop ambient layer (only rendered when stage has a solid background color)
  const backRefs = [];
  const backCanvases = [];
  let centerShadow = null;
  if (!isTransparentStage) {
    const backdropWrap = document.createElement("div");
    backdropWrap.setAttribute("aria-hidden", "true");
    backdropWrap.style.cssText = "position:absolute;inset:0;overflow:hidden;";
    stage.appendChild(backdropWrap);

    for (let i = 0; i < n; i++) {
      const b = document.createElement("div");
      b.style.cssText = "position:absolute;opacity:0;visibility:hidden;";
      const cv = document.createElement("canvas");
      cv.style.cssText = "width:100%;height:100%;display:block;";
      b.appendChild(cv);
      backdropWrap.appendChild(b);
      backRefs.push(b);
      backCanvases.push(cv);
    }

    centerShadow = document.createElement("div");
    centerShadow.style.cssText = "position:absolute;z-index:3;";
    backdropWrap.appendChild(centerShadow);

    const sideVignette = document.createElement("div");
    sideVignette.style.cssText = `position:absolute;inset:0;z-index:3;background:linear-gradient(90deg, color-mix(in srgb, ${stageColor} 30%, transparent) 0%, transparent 32%, transparent 62%, color-mix(in srgb, ${stageColor} 45%, transparent) 100%);`;
    backdropWrap.appendChild(sideVignette);

    const floorGrad = document.createElement("div");
    floorGrad.style.cssText = `position:absolute;inset:0;z-index:4;background:linear-gradient(180deg, ${FLOOR.map(
      ([o, a]) => `color-mix(in srgb, ${stageColor} ${a}%, transparent) ${o}%`
    ).join(", ")});`;
    backdropWrap.appendChild(floorGrad);
  }

  // Covers layer
  const coversWrap = document.createElement("div");
  coversWrap.style.cssText = "position:absolute;inset:0;";
  stage.appendChild(coversWrap);

  const wrapRefs = [];
  const cardRefs = [];
  const clipRefs = [];
  const fadeRefs = [];
  const shadowRefs = [];
  const ringRefs = [];

  items.forEach((it, i) => {
    const wrap = document.createElement("div");
    wrap.style.cssText = "position:absolute;inset:0;pointer-events:none;visibility:hidden;";

    const card = document.createElement("div");
    card.dataset.cfI = String(i);
    card.setAttribute("role", "button");
    card.tabIndex = -1;
    card.setAttribute("aria-label", `${it.title}${it.subtitle ? `, ${it.subtitle}` : ""}`);
    card.style.cssText =
      "position:absolute;left:0;top:0;transform-origin:50% 50%;pointer-events:auto;will-change:transform;";

    const sh = document.createElement("div");
    sh.style.cssText = "position:absolute;inset:0;opacity:0;";
    card.appendChild(sh);

    const clip = document.createElement("div");
    clip.style.cssText = `position:absolute;inset:0;overflow:hidden;background:${isTransparentStage ? "#1c1826" : stageColor};`;

    if (it.src) {
      const img = document.createElement("img");
      img.src = it.src;
      img.alt = it.alt || it.title;
      img.draggable = false;
      img.decoding = "async";
      img.style.cssText = "width:100%;height:100%;object-fit:cover;display:block;";
      if (backCanvases[i]) {
        img.onload = () => drawGlow(img, img.naturalWidth, img.naturalHeight, backCanvases[i]);
      }
      clip.appendChild(img);
    } else {
      const cv = document.createElement("canvas");
      cv.style.cssText = "width:100%;height:100%;display:block;";
      drawFallbackCover(cv, it.title);
      if (backCanvases[i]) {
        drawGlow(cv, cv.width, cv.height, backCanvases[i]);
      }
      clip.appendChild(cv);
    }

    const fadeEl = document.createElement("div");
    fadeEl.style.cssText = isTransparentStage
      ? "position:absolute;inset:0;background:rgba(12, 10, 18, 0.32);opacity:0;pointer-events:none;"
      : `position:absolute;inset:0;background:linear-gradient(180deg, transparent ${FADE_FROM * 100}%, ${stageColor} ${FADE_TO * 100}%);opacity:0;pointer-events:none;`;
    clip.appendChild(fadeEl);

    // Bottom caption scrim for strong legibility over bright album covers
    const scrimEl = document.createElement("div");
    scrimEl.style.cssText =
      "position:absolute;inset:auto 0 0 0;height:42%;background:linear-gradient(180deg, transparent 0%, rgba(0,0,0,0.68) 100%);pointer-events:none;";
    clip.appendChild(scrimEl);

    const badge = buildScoreBadge(it.score);
    if (badge) {
      badge.style.opacity = "0";
      clip.appendChild(badge);
    }

    card.appendChild(clip);
    wrap.appendChild(card);
    coversWrap.appendChild(wrap);

    wrapRefs.push(wrap);
    cardRefs.push(card);
    clipRefs.push(clip);
    fadeRefs.push(fadeEl);
    shadowRefs.push(sh);
    ringRefs.push(badge);
  });

  // Far-left edge sink (only when solid dark stage is enabled)
  if (!isTransparentStage) {
    const leftEdge = document.createElement("div");
    leftEdge.setAttribute("aria-hidden", "true");
    leftEdge.style.cssText = `position:absolute;inset:0;z-index:2000;pointer-events:none;background:linear-gradient(90deg, ${EDGE.map(
      ([o, a]) => `color-mix(in srgb, ${stageColor} ${a}%, transparent) ${o}%`
    ).join(", ")});`;
    stage.appendChild(leftEdge);
  }

  // Captions layer
  const capsWrap = document.createElement("div");
  capsWrap.setAttribute("aria-hidden", "true");
  capsWrap.style.cssText = "position:absolute;inset:0;z-index:2001;pointer-events:none;";
  stage.appendChild(capsWrap);

  const capRefs = [];
  const capTitleRefs = [];
  const capSubRefs = [];
  items.forEach((it) => {
    const cap = document.createElement("div");
    cap.style.cssText = `position:absolute;left:0;opacity:0;visibility:hidden;font-family:${font};text-align:center;color:${captionColor};text-shadow:0 2px 10px rgba(0,0,0,0.65);`;
    const titleEl = document.createElement("div");
    titleEl.textContent = it.title;
    titleEl.style.cssText =
      "position:absolute;left:0;right:0;line-height:1.1;font-weight:700;letter-spacing:-0.01em;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;";
    cap.appendChild(titleEl);
    let subEl = null;
    if (it.subtitle) {
      subEl = document.createElement("div");
      subEl.textContent = it.subtitle;
      subEl.style.cssText =
        "position:absolute;left:0;right:0;line-height:1.1;font-weight:500;opacity:0.76;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;";
      cap.appendChild(subEl);
    }
    capsWrap.appendChild(cap);
    capRefs.push(cap);
    capTitleRefs.push(titleEl);
    capSubRefs.push(subEl);
  });

  const liveRegion = document.createElement("div");
  liveRegion.setAttribute("aria-live", "polite");
  liveRegion.style.cssText =
    "position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0 0 0 0);white-space:nowrap;";
  root.appendChild(liveRegion);

  function applyLayout(L) {
    st.layout = L;
    st.clipCache = [];
    const S = L.S;
    const ringPad = 5;

    focusSvg.setAttribute("width", String(L.sw + ringPad * 2 + 4));
    focusSvg.setAttribute("height", String(L.sh + ringPad * 2 + 4));
    focusSvg.style.left = `${L.sx - ringPad - 2}px`;
    focusSvg.style.top = `${L.sy - ringPad - 2}px`;
    focusPath.setAttribute(
      "d",
      squircle(L.sw + ringPad * 2, L.sh + ringPad * 2, STAGE_CORNER * L.sh + ringPad, STAGE_CORNER_N, 2, 2)
    );

    stage.style.left = `${L.sx}px`;
    stage.style.top = `${L.sy}px`;
    stage.style.width = `${L.sw}px`;
    stage.style.height = `${L.sh}px`;
    stage.style.clipPath = isTransparentStage
      ? "none"
      : `path("${squircle(L.sw, L.sh, STAGE_CORNER * L.sh, STAGE_CORNER_N)}")`;

    for (let i = 0; i < n; i++) {
      if (backRefs[i]) {
        backRefs[i].style.left = `${L.sw * 0.02}px`;
        backRefs[i].style.top = `${-L.sh * 0.15}px`;
        backRefs[i].style.width = `${L.sw * 1.06}px`;
        backRefs[i].style.height = `${L.sh * 2.2}px`;
      }

      cardRefs[i].style.width = `${S}px`;
      cardRefs[i].style.height = `${S}px`;
      shadowRefs[i].style.borderRadius = `${(S * 0.05).toFixed(1)}px`;
      shadowRefs[i].style.boxShadow = isTransparentStage
        ? `0 ${(S * 0.04).toFixed(1)}px ${(S * 0.12).toFixed(1)}px -${(S * 0.02).toFixed(1)}px rgba(15, 10, 28, 0.34)`
        : `0 ${(S * 0.012).toFixed(1)}px ${(S * 0.05).toFixed(1)}px rgba(0, 0, 0, 0.32)`;
      clipRefs[i].dataset.k = "";

      const titlePx = Math.max(13, S * TITLE.size);
      const subPx = Math.max(11, S * SUB.size);
      capRefs[i].style.top = `${L.cy - S / 2}px`;
      capRefs[i].style.width = `${S * 0.92}px`;
      capRefs[i].style.height = `${S}px`;
      capTitleRefs[i].style.top = `${S * TITLE.base - 0.86 * titlePx}px`;
      capTitleRefs[i].style.fontSize = `${titlePx}px`;
      if (capSubRefs[i]) {
        capSubRefs[i].style.top = `${S * TITLE.base + Math.max(subPx * 1.22, S * (SUB.base - TITLE.base)) - 0.86 * subPx}px`;
        capSubRefs[i].style.fontSize = `${subPx}px`;
      }
    }

    if (centerShadow) {
      centerShadow.style.left = `${L.cx - S * 0.5}px`;
      centerShadow.style.top = `${L.cy - S * 0.5}px`;
      centerShadow.style.width = `${S}px`;
      centerShadow.style.height = `${S}px`;
      centerShadow.style.borderRadius = `${S * 0.06}px`;
      centerShadow.style.boxShadow = `0 0 ${(S * 0.09).toFixed(1)}px ${(S * 0.02).toFixed(1)}px rgba(0, 0, 0, 0.55)`;
    }
  }

  function paint(pos, t) {
    const L = st.layout;
    if (!L) {
      return;
    }
    const swayDeg = st.reduced ? 0 : 1.2 * clamp(sway, 0, 1) * Math.sin((Math.PI * 2 * t) / 6);
    const S = L.S;
    const offs = [];
    let A = -1;
    let B = -1;
    for (let i = 0; i < n; i++) {
      let o = i - pos;
      if (loop) {
        o = mod(o + n / 2, n) - n / 2;
      }
      offs.push(o);
      if (o < 0 && o > -1 && (A < 0 || o > offs[A])) {
        A = i;
      }
      if (o >= 0 && o < 1 && (B < 0 || o < offs[B])) {
        B = i;
      }
    }
    const poses = offs.map((o) => pose(L, o, swayDeg));
    let cutX = NaN;
    if (A >= 0 && B >= 0) {
      const a = poses[A];
      const b = poses[B];
      const tA = Math.tan(a.theta);
      const tB = Math.tan(b.theta);
      if (tA + tB > 1e-4) {
        cutX = (0.6 * b.u - 0.6 * a.u + a.x * tA + b.x * tB) / (tA + tB);
      }
    }

    for (let i = 0; i < n; i++) {
      const wrap = wrapRefs[i];
      const card = cardRefs[i];
      const q = poses[i];
      const vis = q.u < 4.2;
      wrap.style.visibility = vis ? "visible" : "hidden";
      const cap = capRefs[i];
      if (!vis) {
        if (cap) {
          cap.style.opacity = "0";
        }
        continue;
      }
      const px = L.cx + q.x * S;
      card.style.transform = `translate3d(${(px - S / 2).toFixed(3)}px, ${(L.cy - S / 2).toFixed(3)}px, 0) scale(${q.k.toFixed(5)}) perspective(${(PERSP * S).toFixed(1)}px) rotateY(${((-q.sgn * q.theta * 180) / Math.PI).toFixed(4)}deg)`;
      wrap.style.zIndex = String(1000 - Math.round(q.u * 100));
      wrap.style.opacity = String(1 - smooth(3, 3.85, q.u));

      let clip = "none";
      if (!Number.isNaN(cutX) && (i === A || i === B)) {
        const front = poses[A].u < poses[B].u ? A : B;
        if (i === front) {
          const cx = L.cx + cutX * S;
          clip =
            i === B
              ? `inset(0 0 0 ${Math.max(0, cx).toFixed(2)}px)`
              : `inset(0 ${Math.max(0, L.sw - cx).toFixed(2)}px 0 0)`;
        }
      }
      if (st.clipCache[i] !== clip) {
        wrap.style.clipPath = clip;
        st.clipCache[i] = clip;
      }

      fadeRefs[i].style.opacity = isTransparentStage
        ? String(Math.min(0.65, q.u * 0.25))
        : String(Math.min(1, q.u));
      shadowRefs[i].style.opacity = isTransparentStage
        ? String(Math.max(0.25, 1 - q.u * 0.28))
        : String(Math.max(0, 1 - q.u * 1.6));
      if (ringRefs[i]) {
        ringRefs[i].style.opacity = (1 - smooth(0, 0.35, q.u)).toFixed(3);
      }

      const clipEl = clipRefs[i];
      const a = lerp(CORNER_C, CORNER_S, q.e) * S;
      const nn = lerp(CORNER_C_N, CORNER_S_N, q.e);
      const key = `${a.toFixed(1)}|${nn.toFixed(2)}`;
      if (clipEl.dataset.k !== key) {
        clipEl.dataset.k = key;
        clipEl.style.clipPath = `path("${squircle(S, S, a, nn)}")`;
        shadowRefs[i].style.borderRadius = `${(a * 0.82).toFixed(1)}px`;
      }

      const op = 1 - smooth(0, 0.26, q.u);
      cap.style.opacity = op.toFixed(3);
      cap.style.transform = `translate3d(${(px - S * 0.46).toFixed(2)}px, 0, 0)`;
      cap.style.visibility = op > 0 ? "visible" : "hidden";
    }

    if (backRefs.length) {
      const base = Math.floor(pos);
      const w = smooth(0, 1, pos - base);
      const ia = mod(base, n);
      const ib = mod(base + 1, n);
      for (let i = 0; i < n; i++) {
        const b = backRefs[i];
        const op = i === ia ? 1 : i === ib ? w : 0;
        b.style.opacity = op.toFixed(3);
        b.style.zIndex = i === ib ? "2" : "1";
        b.style.visibility = op > 0.001 ? "visible" : "hidden";
      }
    }
  }

  function updateAria(idx) {
    const cur = items[idx];
    if (cur) {
      liveRegion.textContent = `${cur.title}${cur.subtitle ? `, ${cur.subtitle}` : ""}. ${idx + 1} de ${n}`;
    }
    cardRefs.forEach((card, i) => {
      if (i === idx) {
        card.setAttribute("aria-current", "true");
      } else {
        card.removeAttribute("aria-current");
      }
    });
  }

  const swaying = () => !st.reduced && sway > 0;

  function frame(now) {
    st.raf = 0;
    const dt = Math.min(0.05, Math.max(0, (now - (st.last || now)) / 1000));
    st.last = now;
    if (!st.dragging && now - st.wheelAt > 160) {
      if (st.reduced) {
        st.pos = st.aim = st.target;
        st.vel = st.aimVel = 0;
      } else {
        let rem = dt;
        while (rem > 0) {
          const h = Math.min(rem, 1 / 240);
          integrate(st, st.target, h);
          rem -= h;
        }
        if (
          Math.abs(st.pos - st.target) < 1e-4 &&
          Math.abs(st.vel) < 1e-3 &&
          Math.abs(st.aim - st.target) < 1e-4
        ) {
          st.pos = st.aim = st.target;
          st.vel = st.aimVel = 0;
        }
      }
    }
    paint(st.pos, (now - st.t0) / 1000);
    const moving = st.dragging || st.pos !== st.target || now - st.wheelAt < 400;
    if (st.visible && !st.hidden && (moving || swaying())) {
      st.raf = requestAnimationFrame(frame);
    }
  }

  function kick() {
    if (!st.raf && st.visible && !st.hidden && st.layout) {
      st.last = performance.now();
      st.raf = requestAnimationFrame(frame);
    }
  }

  function requestIndex(t) {
    const tt = loop ? t : clamp(t, 0, n - 1);
    st.target = tt;
    const idx = mod(tt, n);
    if (idx !== st.emitted) {
      st.emitted = idx;
      updateAria(idx);
      onIndexChange?.(idx, items[idx]);
    }
    kick();
  }

  const pxPer = () => (st.layout ? st.layout.S * 0.5 : 200);
  const nearest = (i) => {
    let o = i - st.target;
    if (loop) {
      o = mod(o + n / 2, n) - n / 2;
    }
    return st.target + o;
  };

  const onPointerDown = (e) => {
    if (e.button !== 0) {
      return;
    }
    const el = e.target.closest?.("[data-cf-i]");
    st.downCard = el ? Number(el.dataset.cfI) : -1;
    st.dragging = true;
    st.moved = false;
    st.startX = e.clientX;
    st.startPos = st.pos;
    st.vel = 0;
    st.aim = st.pos;
    st.aimVel = 0;
    st.samples = [{ t: performance.now(), p: st.pos }];
    stage.style.cursor = "grabbing";
    stage.setPointerCapture?.(e.pointerId);
    kick();
  };

  const onPointerMove = (e) => {
    if (!st.dragging) {
      return;
    }
    const dx = e.clientX - st.startX;
    if (!st.moved && Math.abs(dx) > 6) {
      st.moved = true;
    }
    if (!st.moved) {
      return;
    }
    let p = st.startPos - dx / pxPer();
    if (!loop) {
      const lo = 0;
      const hi = n - 1;
      if (p < lo) {
        p = lo - (1 - 1 / (1 + (lo - p) * 0.6)) / 0.6;
      }
      if (p > hi) {
        p = hi + (1 - 1 / (1 + (p - hi) * 0.6)) / 0.6;
      }
    }
    st.pos = p;
    const now = performance.now();
    st.samples.push({ t: now, p });
    while (st.samples.length > 2 && now - st.samples[0].t > 100) {
      st.samples.shift();
    }
  };

  const onPointerUp = (e) => {
    if (!st.dragging) {
      return;
    }
    st.dragging = false;
    stage.style.cursor = "grab";
    stage.releasePointerCapture?.(e.pointerId);
    if (!st.moved) {
      if (st.downCard >= 0) {
        const t = nearest(st.downCard);
        if (t === st.target && Math.abs(st.pos - st.target) < 0.5) {
          const idx = mod(t, n);
          onSelect?.(idx, items[idx]);
        } else {
          requestIndex(t);
        }
      }
      return;
    }
    const a = st.samples[0];
    const b = st.samples[st.samples.length - 1];
    const v = b && a && b.t - a.t > 8 ? ((b.p - a.p) / (b.t - a.t)) * 1000 : 0;
    st.vel = st.reduced ? 0 : clamp(v, -30, 30);
    st.aim = st.pos;
    st.aimVel = st.vel;
    const proj = st.pos + st.vel * 0.2;
    requestIndex(clamp(Math.round(proj), Math.round(st.pos) - 6, Math.round(st.pos) + 6));
  };

  const onWheel = (e) => {
    const unit = e.deltaMode === 1 ? 16 : e.deltaMode === 2 ? 400 : 1;
    const dx = e.deltaX * unit;
    const dy = e.deltaY * unit;
    const now = performance.now();
    if (Math.abs(dx) > Math.abs(dy) || (e.shiftKey && dy)) {
      e.preventDefault();
      const d = Math.abs(dx) > Math.abs(dy) ? dx : dy;
      let p = st.pos + d / pxPer();
      if (!loop) {
        p = clamp(p, -0.35, n - 1 + 0.35);
      }
      st.pos = p;
      st.vel = 0;
      st.aim = p;
      st.aimVel = 0;
      st.wheelAt = now;
      clearTimeout(st.wheelTimer);
      st.wheelTimer = setTimeout(() => requestIndex(Math.round(st.pos)), 150);
      kick();
    }
  };

  const onKeyDown = (e) => {
    let t = null;
    if (e.key === "ArrowRight") {
      t = st.target + 1;
    } else if (e.key === "ArrowLeft") {
      t = st.target - 1;
    } else if (e.key === "Home") {
      t = nearest(0);
    } else if (e.key === "End") {
      t = nearest(n - 1);
    } else if (e.key === "Enter" || e.key === " ") {
      e.preventDefault();
      const idx = mod(st.target, n);
      onSelect?.(idx, items[idx]);
      return;
    }
    if (t === null) {
      return;
    }
    e.preventDefault();
    requestIndex(t);
  };

  const onFocus = (e) => {
    st.focus = true;
    let fv = true;
    try {
      fv = e.target.matches(":focus-visible");
    } catch {
      fv = true;
    }
    if (e.target === root) {
      focusSvg.style.opacity = fv ? "1" : "0";
    }
  };

  const onBlur = (e) => {
    if (!root.contains(e.relatedTarget)) {
      st.focus = false;
      focusSvg.style.opacity = "0";
    }
  };

  const mq =
    typeof window !== "undefined" && window.matchMedia
      ? window.matchMedia("(prefers-reduced-motion: reduce)")
      : null;
  st.reduced = Boolean(mq?.matches);
  const onMq = () => {
    st.reduced = Boolean(mq?.matches);
    kick();
  };
  mq?.addEventListener?.("change", onMq);

  const measure = () => {
    const r = root.getBoundingClientRect();
    if (r.width < 2 || r.height < 2) {
      return;
    }
    const prev = st.layout;
    if (prev && Math.abs(prev.W - r.width) < 0.5 && Math.abs(prev.H - r.height) < 0.5) {
      return;
    }
    applyLayout(computeLayout(r.width, r.height));
    paint(st.pos, (performance.now() - st.t0) / 1000);
    kick();
  };

  const ro = typeof ResizeObserver !== "undefined" ? new ResizeObserver(measure) : null;
  ro?.observe(root);

  const io =
    typeof IntersectionObserver !== "undefined"
      ? new IntersectionObserver((es) => {
          st.visible = es.some((e) => e.isIntersecting);
          if (st.visible) {
            kick();
          }
        })
      : null;
  io?.observe(root);

  const onVis = () => {
    st.hidden = document.hidden;
    if (!st.hidden) {
      kick();
    }
  };

  stage.addEventListener("pointerdown", onPointerDown);
  stage.addEventListener("pointermove", onPointerMove);
  stage.addEventListener("pointerup", onPointerUp);
  stage.addEventListener("pointercancel", onPointerUp);
  stage.addEventListener("wheel", onWheel, { passive: false });
  root.addEventListener("keydown", onKeyDown);
  root.addEventListener("focus", onFocus, true);
  root.addEventListener("blur", onBlur, true);
  document.addEventListener("visibilitychange", onVis);

  updateAria(start);
  measure();

  return () => {
    if (st.raf) {
      cancelAnimationFrame(st.raf);
    }
    clearTimeout(st.wheelTimer);
    ro?.disconnect();
    io?.disconnect();
    mq?.removeEventListener?.("change", onMq);
    stage.removeEventListener("pointerdown", onPointerDown);
    stage.removeEventListener("pointermove", onPointerMove);
    stage.removeEventListener("pointerup", onPointerUp);
    stage.removeEventListener("pointercancel", onPointerUp);
    stage.removeEventListener("wheel", onWheel);
    root.removeEventListener("keydown", onKeyDown);
    root.removeEventListener("focus", onFocus, true);
    root.removeEventListener("blur", onBlur, true);
    document.removeEventListener("visibilitychange", onVis);
    root.innerHTML = "";
  };
}
