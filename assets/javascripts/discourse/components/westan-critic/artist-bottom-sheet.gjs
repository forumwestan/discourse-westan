import Component from "@glimmer/component";
import { action } from "@ember/object";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { LinkTo } from "@ember/routing";
import { tracked } from "@glimmer/tracking";
import didInsert from "@ember/render-modifiers/modifiers/did-insert";
import dIcon from "discourse/helpers/d-icon";
import ScoreRing from "./score-ring";

export default class ArtistBottomSheet extends Component {
  @tracked filter = "all";
  @tracked visible = false;

  cleanupSheet = null;
  closeTimer = 0;

  get folder() {
    return this.args.folder;
  }

  get hasBothTypes() {
    return Boolean(this.folder?.albumCount > 0 && this.folder?.singleCount > 0);
  }

  get filteredItems() {
    const items = this.folder?.items || [];
    if (this.filter === "album") {
      return items.filter((item) => item.album_type !== "single");
    }
    if (this.filter === "single") {
      return items.filter((item) => item.album_type === "single");
    }
    return items;
  }

  get decoratedItems() {
    return this.filteredItems.map((review) => ({
      ...review,
      routeName:
        review.album_type === "single"
          ? "westan-critic.single"
          : "westan-critic.album",
      typeLabel: review.album_type === "single" ? "Single" : "Álbum",
      typeClass: review.album_type === "single" ? "is-single" : "is-album",
      title: review.album_title || "Sem título",
      excerpt: (review.body || "").trim(),
    }));
  }

  get isAllFilter() {
    return this.filter === "all";
  }

  get isAlbumFilter() {
    return this.filter === "album";
  }

  get isSingleFilter() {
    return this.filter === "single";
  }

  willDestroy() {
    super.willDestroy(...arguments);
    window.clearTimeout(this.closeTimer);
    this.cleanupSheet?.();
    this.cleanupSheet = null;
  }

  @action
  setFilter(next) {
    this.filter = next;
  }

  @action
  requestClose() {
    if (!this.visible) {
      this.args.onClose?.();
      return;
    }
    this.visible = false;
    const reduced =
      typeof window !== "undefined" &&
      window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    window.clearTimeout(this.closeTimer);
    this.closeTimer = window.setTimeout(
      () => {
        this.args.onClose?.();
      },
      reduced ? 40 : 320
    );
  }

  @action
  handleLinkClick() {
    this.args.onClose?.();
  }

  @action
  setupSheet(overlayEl) {
    this.cleanupSheet?.();
    if (!overlayEl || typeof window === "undefined") {
      return;
    }

    const panelEl = overlayEl.querySelector(".wc-sheet__panel");
    const backdropEl = overlayEl.querySelector(".wc-sheet__backdrop");
    const handleEl = overlayEl.querySelector(".wc-sheet__drag-zone");
    const bodyEl = overlayEl.querySelector(".wc-sheet__body");

    document.body.classList.add("wc-sheet-open");

    requestAnimationFrame(() => {
      if (!this.isDestroying && !this.isDestroyed) {
        this.visible = true;
      }
      panelEl?.focus({ preventScroll: true });
    });

    const onKeyDown = (event) => {
      if (event.key === "Escape") {
        event.preventDefault();
        this.requestClose();
      }
    };
    document.addEventListener("keydown", onKeyDown);

    // Two-phase direct manipulation drag-to-dismiss (1:1 track + velocity/distance release)
    let dragging = false;
    let startY = 0;
    let currentDy = 0;
    let samples = [];

    const onPointerDown = (event) => {
      if (event.button !== 0 || !panelEl) {
        return;
      }
      if (event.target.closest?.("button, a, input")) {
        return;
      }
      if (event.currentTarget === bodyEl && bodyEl.scrollTop > 0) {
        return;
      }
      dragging = true;
      startY = event.clientY;
      currentDy = 0;
      samples = [{ t: performance.now(), y: event.clientY }];
      panelEl.style.transition = "none";
      if (backdropEl) {
        backdropEl.style.transition = "none";
      }
      event.currentTarget.setPointerCapture?.(event.pointerId);
    };

    const onPointerMove = (event) => {
      if (!dragging || !panelEl) {
        return;
      }
      const rawDy = event.clientY - startY;
      if (rawDy < 0) {
        // Rubber-band resistance when dragging upward past resting top
        currentDy = rawDy * 0.18;
      } else {
        currentDy = rawDy;
      }
      panelEl.style.transform = `translate3d(0, ${currentDy.toFixed(1)}px, 0)`;

      if (backdropEl) {
        const height = panelEl.offsetHeight || 400;
        const progress = Math.max(0, Math.min(1, currentDy / height));
        backdropEl.style.opacity = String((1 - progress * 0.85).toFixed(3));
      }

      const now = performance.now();
      samples.push({ t: now, y: event.clientY });
      while (samples.length > 2 && now - samples[0].t > 100) {
        samples.shift();
      }
    };

    const onPointerUp = (event) => {
      if (!dragging || !panelEl) {
        return;
      }
      dragging = false;
      event.currentTarget.releasePointerCapture?.(event.pointerId);
      panelEl.style.transition = "";
      if (backdropEl) {
        backdropEl.style.transition = "";
        backdropEl.style.opacity = "";
      }

      const first = samples[0];
      const last = samples[samples.length - 1];
      const dt = last && first ? last.t - first.t : 0;
      const vy = dt > 8 ? ((last.y - first.y) / dt) * 1000 : 0;
      const height = panelEl.offsetHeight || 400;
      const threshold = Math.min(140, height * 0.34);

      if (currentDy > threshold || vy > 550) {
        panelEl.style.transform = "";
        this.requestClose();
      } else {
        panelEl.style.transform = "";
      }
    };

    handleEl?.addEventListener("pointerdown", onPointerDown);
    handleEl?.addEventListener("pointermove", onPointerMove);
    handleEl?.addEventListener("pointerup", onPointerUp);
    handleEl?.addEventListener("pointercancel", onPointerUp);

    this.cleanupSheet = () => {
      document.body.classList.remove("wc-sheet-open");
      document.removeEventListener("keydown", onKeyDown);
      handleEl?.removeEventListener("pointerdown", onPointerDown);
      handleEl?.removeEventListener("pointermove", onPointerMove);
      handleEl?.removeEventListener("pointerup", onPointerUp);
      handleEl?.removeEventListener("pointercancel", onPointerUp);
    };
  }

  <template>
    <div
      class={{if this.visible "wc-sheet is-open" "wc-sheet"}}
      role="dialog"
      aria-modal="true"
      aria-labelledby="wc-sheet-artist-title"
      {{didInsert this.setupSheet}}
    >
      <div class="wc-sheet__backdrop" {{on "click" this.requestClose}}></div>

      <div class="wc-sheet__panel" tabindex="-1">
        <div class="wc-sheet__drag-zone">
          <div class="wc-sheet__grabber" aria-hidden="true"></div>

          <header class="wc-sheet__header">
            <div class="wc-sheet__title-group">
              <h2 id="wc-sheet-artist-title">{{this.folder.artist}}</h2>
              <p>{{this.folder.metaLabel}}</p>
            </div>

            <div class="wc-sheet__header-right">
              {{#if this.folder.avgScore}}
                <ScoreRing
                  @score={{this.folder.avgScore}}
                  @label="Média do artista"
                  @inline={{true}}
                />
              {{/if}}
              <button
                type="button"
                class="wc-sheet__close"
                aria-label="Fechar"
                {{on "click" this.requestClose}}
              >
                {{dIcon "xmark"}}
              </button>
            </div>
          </header>
        </div>

        {{#if this.hasBothTypes}}
          <div class="wc-sheet__filters" role="group" aria-label="Filtrar por tipo">
            <button
              type="button"
              class={{if this.isAllFilter "is-active"}}
              aria-pressed={{if this.isAllFilter "true" "false"}}
              {{on "click" (fn this.setFilter "all")}}
            >
              Todos ({{this.folder.items.length}})
            </button>
            <button
              type="button"
              class={{if this.isAlbumFilter "is-active"}}
              aria-pressed={{if this.isAlbumFilter "true" "false"}}
              {{on "click" (fn this.setFilter "album")}}
            >
              Álbuns ({{this.folder.albumCount}})
            </button>
            <button
              type="button"
              class={{if this.isSingleFilter "is-active"}}
              aria-pressed={{if this.isSingleFilter "true" "false"}}
              {{on "click" (fn this.setFilter "single")}}
            >
              Singles ({{this.folder.singleCount}})
            </button>
          </div>
        {{/if}}

        <div class="wc-sheet__body">
          <ul class="wc-sheet__list">
            {{#each this.decoratedItems key="id" as |item|}}
              <li>
                <LinkTo
                  @route={{item.routeName}}
                  @model={{item.album_slug}}
                  class="wc-sheet__item"
                  {{on "click" this.handleLinkClick}}
                >
                  <div class="wc-sheet__item-cover">
                    {{#if item.album_cover_url}}
                      <img src={{item.album_cover_url}} alt={{item.title}} loading="lazy" />
                    {{else}}
                      <span>{{item.title}}</span>
                    {{/if}}
                  </div>

                  <div class="wc-sheet__item-meta">
                    <div class="wc-sheet__item-top">
                      <strong>{{item.title}}</strong>
                      <span class="wc-sheet__type-badge {{item.typeClass}}">{{item.typeLabel}}</span>
                    </div>
                    {{#if item.excerpt}}
                      <p class="wc-sheet__item-excerpt">{{item.excerpt}}</p>
                    {{/if}}
                  </div>

                  <div class="wc-sheet__item-score">
                    <ScoreRing @score={{item.score}} @label="Sua nota" @inline={{true}} />
                  </div>
                </LinkTo>
              </li>
            {{/each}}
          </ul>
        </div>
      </div>
    </div>
  </template>
}
