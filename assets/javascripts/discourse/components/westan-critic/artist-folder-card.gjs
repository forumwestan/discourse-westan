import Component from "@glimmer/component";
import { action } from "@ember/object";
import { on } from "@ember/modifier";
import { htmlSafe } from "@ember/template";
import didInsert from "@ember/render-modifiers/modifiers/did-insert";
import ScoreRing from "./score-ring";
import {
  ART_PRESET_NAMES,
  BACK_PATH,
  FOLDER_FRONT_H,
  FOLDER_H,
  FOLDER_HEADROOM,
  FOLDER_MAX_VISIBLE,
  FOLDER_W,
  FRONT_PATH,
  fanSlot,
  hashString,
  paintFolderArt,
  rng,
} from "../../lib/westan-glass-folder-art";

let uidCounter = 0;

export default class ArtistFolderCard extends Component {
  uid = `wgf-${++uidCounter}`;
  cleanupRoot = null;
  artLive = true;

  get folder() {
    return this.args.folder || {};
  }

  get backClipStyle() {
    return htmlSafe(`clip-path: path('${BACK_PATH}')`);
  }

  get frontClipStyle() {
    return htmlSafe(`clip-path: path('${FRONT_PATH}')`);
  }

  get backPath() {
    return BACK_PATH;
  }

  get frontPath() {
    return FRONT_PATH;
  }

  get backViewBox() {
    return `0 0 ${FOLDER_W} ${FOLDER_H}`;
  }

  get frontViewBox() {
    return `0 0 ${FOLDER_W} ${FOLDER_FRONT_H}`;
  }

  get rimGradientId() {
    return `gf-rim-${this.uid}`;
  }

  get rimStrokeRef() {
    return `url(#${this.rimGradientId})`;
  }

  get artPreset() {
    const hash = hashString(this.folder.artist || "artist");
    return ART_PRESET_NAMES[hash % ART_PRESET_NAMES.length];
  }

  get artSeed() {
    return (hashString(this.folder.artist || "artist") % 19) + 1;
  }

  get visibleSheets() {
    const items = this.folder.items || [];
    const slice = items.slice(0, FOLDER_MAX_VISIBLE).reverse();
    return slice.map((review, index) => {
      const slot = fanSlot(index, slice.length);
      const jitter = rng(hashString(review.album_title || String(review.id)) + index);
      const jx = ((jitter() - 0.5) * 10).toFixed(2);
      const jr = ((jitter() - 0.5) * 3.2).toFixed(2);
      const depth = slice.length - 1 - index;
      return {
        id: review.id,
        title: review.album_title || "Sem título",
        coverUrl: review.album_cover_url || "",
        score: review.score ? `${Math.round(Number(review.score))}` : "",
        hasCover: Boolean(review.album_cover_url),
        style: htmlSafe(
          `--gf-slot: ${slot}; --gf-depth: ${depth}; --gf-jx: ${jx}px; --gf-jr: ${jr}deg; z-index: ${index + 1};`
        ),
      };
    });
  }

  get ariaLabel() {
    return `Abrir pasta de ${this.folder.artist}, ${this.folder.metaLabel}`;
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.artLive = false;
    this.cleanupRoot?.();
    this.cleanupRoot = null;
  }

  @action
  setupRoot(root) {
    this.cleanupRoot?.();
    if (!root || typeof window === "undefined") {
      return;
    }

    const stage = root.querySelector(".gf-stage");
    let raf = 0;
    let px = 0;
    let py = 0;
    let enterTimer = 0;

    const syncScale = () => {
      const w = root.clientWidth;
      if (!w || !stage) {
        return;
      }
      const k = w / FOLDER_W;
      root.style.height = `${((FOLDER_H + FOLDER_HEADROOM) * k).toFixed(2)}px`;
      stage.style.transform = `translateY(${(FOLDER_HEADROOM * k).toFixed(2)}px) scale(${k.toFixed(5)})`;
    };

    const writePointer = () => {
      raf = 0;
      root.style.setProperty("--gf-px", px.toFixed(3));
      root.style.setProperty("--gf-py", py.toFixed(3));
    };

    const onMove = (e) => {
      if (e.pointerType === "touch") {
        return;
      }
      const r = root.getBoundingClientRect();
      if (!r.width || !r.height) {
        return;
      }
      px = ((e.clientX - r.left) / r.width) * 2 - 1;
      py = ((e.clientY - r.top) / r.height) * 2 - 1;
      if (!raf) {
        raf = requestAnimationFrame(writePointer);
      }
    };

    const onLeave = () => {
      px = 0;
      py = 0;
      if (!raf) {
        raf = requestAnimationFrame(writePointer);
      }
    };

    const ro = typeof ResizeObserver !== "undefined" ? new ResizeObserver(syncScale) : null;
    ro?.observe(root);
    syncScale();

    const delay = Math.min(Number(this.args.index || 0) * 55, 360);
    const io =
      typeof IntersectionObserver !== "undefined"
        ? new IntersectionObserver(
            (entries) => {
              if (!entries.some((e) => e.isIntersecting)) {
                return;
              }
              io.disconnect();
              enterTimer = window.setTimeout(() => {
                root.setAttribute("data-entered", "");
              }, delay);
            },
            { threshold: 0.15 }
          )
        : null;

    if (io) {
      io.observe(root);
    } else {
      root.setAttribute("data-entered", "");
    }

    root.addEventListener("pointermove", onMove);
    root.addEventListener("pointerleave", onLeave);

    this.cleanupRoot = () => {
      cancelAnimationFrame(raf);
      window.clearTimeout(enterTimer);
      ro?.disconnect();
      io?.disconnect();
      root.removeEventListener("pointermove", onMove);
      root.removeEventListener("pointerleave", onLeave);
    };
  }

  @action
  setupArtCanvas(canvas) {
    if (!canvas || typeof window === "undefined") {
      return;
    }
    this.artLive = true;
    paintFolderArt(this.artPreset, this.artSeed, 220, 180).then((src) => {
      if (!this.artLive || !canvas.isConnected) {
        return;
      }
      canvas.width = src.width;
      canvas.height = src.height;
      canvas.getContext("2d")?.drawImage(src, 0, 0);
      canvas.setAttribute("data-ready", "");
    });
  }

  @action
  handleOpen(event) {
    this.args.onOpen?.(this.folder, event.currentTarget);
  }

  <template>
    <div
      class="gf-root wgf-folder"
      data-place="bottom-left"
      {{didInsert this.setupRoot}}
    >
      <div class="gf-stage">
        <div class="gf-tilt">
          <div class="gf-shadow" aria-hidden="true"></div>

          <div class="gf-back" style={{this.backClipStyle}} aria-hidden="true">
            <canvas
              class="gf-art"
              aria-hidden="true"
              {{didInsert this.setupArtCanvas}}
            ></canvas>
            <div class="gf-back-sheen"></div>
          </div>

          <svg class="gf-rim gf-back-rim" viewBox={{this.backViewBox}} aria-hidden="true">
            <path d={{this.backPath}} />
          </svg>

          <div class="gf-files" aria-hidden="true">
            {{#each this.visibleSheets key="id" as |sheet|}}
              <div
                class={{if sheet.hasCover "gf-sheet gf-sheet--art" "gf-sheet"}}
                style={{sheet.style}}
              >
                {{#if sheet.hasCover}}
                  <img
                    class="gf-sheet-art"
                    src={{sheet.coverUrl}}
                    alt=""
                    loading="lazy"
                    draggable="false"
                  />
                {{else}}
                  <span class="gf-lines">
                    <i class="gf-line-a"></i>
                    <i class="gf-line-b"></i>
                    <i class="gf-line-c"></i>
                    <i class="gf-line-d"></i>
                  </span>
                {{/if}}
                <span class="gf-sheet-head">
                  <span class="gf-sheet-name">{{sheet.title}}</span>
                  {{#if sheet.score}}
                    <span class="gf-sheet-meta">{{sheet.score}}</span>
                  {{/if}}
                </span>
              </div>
            {{/each}}
          </div>

          <div class="gf-front" style={{this.frontClipStyle}}>
            <div class="gf-tint" aria-hidden="true"></div>
            <div class="gf-spec" aria-hidden="true"></div>
            <svg class="gf-rim gf-front-rim" viewBox={{this.frontViewBox}} aria-hidden="true">
              <defs>
                <linearGradient id={{this.rimGradientId}} x1="0" y1="0" x2="0" y2="1">
                  <stop offset="0" stop-color="#fff" stop-opacity="0.95" />
                  <stop offset="0.35" stop-color="#fff" stop-opacity="0.35" />
                  <stop offset="1" stop-color="#fff" stop-opacity="0.12" />
                </linearGradient>
              </defs>
              <path d={{this.frontPath}} stroke={{this.rimStrokeRef}} />
            </svg>

            <button
              type="button"
              class="gf-hit"
              aria-label={{this.ariaLabel}}
              aria-haspopup="dialog"
              {{on "click" this.handleOpen}}
            ></button>

            <div class="gf-label">
              <span class="gf-title">{{this.folder.artist}}</span>
              <span class="gf-meta">{{this.folder.metaLabel}}</span>
            </div>
          </div>

          {{#if this.folder.avgScore}}
            <div class="gf-score-corner" aria-hidden="true">
              <ScoreRing @score={{this.folder.avgScore}} @inline={{true}} @size="lg" />
            </div>
          {{/if}}
        </div>
      </div>
    </div>
  </template>
}
