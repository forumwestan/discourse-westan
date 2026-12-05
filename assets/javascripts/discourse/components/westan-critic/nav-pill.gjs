import Component from "@glimmer/component";
import { action } from "@ember/object";
import { LinkTo } from "@ember/routing";
import { service } from "@ember/service";
import didInsert from "@ember/render-modifiers/modifiers/did-insert";
import { i18n } from "discourse-i18n";

export default class CriticNavPill extends Component {
  @service router;

  cleanup = null;

  get shouldShow() {
    const hiddenRoutes = [
      "westan-critic.add",
      "westan-critic.album",
      "westan-critic.single",
      "westan-critic.album-review",
      "westan-critic.single-review",
    ];
    return !hiddenRoutes.includes(this.router.currentRouteName);
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.cleanup?.();
  }

  @action
  setupPill(list) {
    this.cleanup?.();
    if (!list || typeof window === "undefined") {
      return;
    }

    let frame = 0;
    let previous = null;
    let pointerTarget = null;
    let pointerTime = 0;

    const getActive = () =>
      list.querySelector("a.active, a[aria-current='page']");

    const place = (active, animate) => {
      if (!active || active.offsetWidth === 0) {
        list.removeAttribute("data-wc-pill");
        return;
      }
      const listRect = list.getBoundingClientRect();
      const activeRect = active.getBoundingClientRect();
      const x = activeRect.left - listRect.left + list.scrollLeft - list.clientLeft;
      const y = activeRect.top - listRect.top + list.scrollTop - list.clientTop;
      list.toggleAttribute("data-wc-pill-moving", Boolean(animate));
      list.style.setProperty("--wc-pill-x", `${x}px`);
      list.style.setProperty("--wc-pill-y", `${y}px`);
      list.style.setProperty("--wc-pill-width", `${activeRect.width}px`);
      list.style.setProperty("--wc-pill-height", `${activeRect.height}px`);
      list.setAttribute("data-wc-pill", "");
    };

    const update = (isResize = false) => {
      frame = 0;
      if (!list.isConnected) {
        return;
      }
      const active = getActive();
      const key = active?.getAttribute("href") || null;
      const changed = key !== previous;
      const now = performance.now();
      const movedByPointer =
        !isResize && changed && previous && key === pointerTarget && now - pointerTime < 1500;
      place(active, movedByPointer);
      if (movedByPointer) {
        pointerTarget = null;
      }
      previous = key;
    };

    const schedule = (isResize = false) => {
      if (!frame) {
        frame = requestAnimationFrame(() => update(isResize));
      }
    };

    const onPointerDown = (event) => {
      const link = event.target?.closest?.("a");
      if (link) {
        pointerTarget = link.getAttribute("href");
        pointerTime = performance.now();
      }
    };

    const onKeyDown = () => {
      pointerTarget = null;
    };

    const observer =
      typeof MutationObserver !== "undefined"
        ? new MutationObserver(() => schedule(false))
        : null;
    observer?.observe(list, {
      childList: true,
      subtree: true,
      attributes: true,
      attributeFilter: ["class", "aria-current"],
    });

    const resize =
      typeof ResizeObserver !== "undefined"
        ? new ResizeObserver(() => schedule(true))
        : null;
    resize?.observe(list);

    list.addEventListener("pointerdown", onPointerDown, { passive: true });
    list.addEventListener("keydown", onKeyDown);

    update(false);

    this.cleanup = () => {
      cancelAnimationFrame(frame);
      observer?.disconnect();
      resize?.disconnect();
      list.removeEventListener("pointerdown", onPointerDown);
      list.removeEventListener("keydown", onKeyDown);
      this.cleanup = null;
    };
  }

  <template>
    {{#if this.shouldShow}}
      <div class="westan-critic__nav-wrap">
        <nav
          class="westan-critic__nav"
          aria-label="Navegação do Westan Critic"
          {{didInsert this.setupPill}}
        >
          <LinkTo @route="westan-critic.index" class="westan-critic__nav-link">{{i18n "westan.critic.nav.home"}}</LinkTo>
          <LinkTo @route="westan-critic.my-reviews" class="westan-critic__nav-link">{{i18n "westan.critic.nav.my_reviews"}}</LinkTo>
          <LinkTo @route="westan-critic.releases" class="westan-critic__nav-link">{{i18n "westan.critic.nav.releases"}}</LinkTo>
          <LinkTo @route="westan-critic.recent" class="westan-critic__nav-link">{{i18n "westan.critic.nav.recent"}}</LinkTo>
        </nav>
      </div>
    {{/if}}
  </template>
}
