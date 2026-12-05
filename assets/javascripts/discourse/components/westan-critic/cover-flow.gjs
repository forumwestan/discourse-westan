import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { LinkTo } from "@ember/routing";
import didInsert from "@ember/render-modifiers/modifiers/did-insert";
import { mountCoverFlow } from "../../lib/westan-cover-flow-engine";

export default class CriticCoverFlow extends Component {
  @service router;

  destroyEngine = null;

  get flowItems() {
    return (this.args.items || []).map((album) => {
      const score = Number(album.avg_user_score || album.avg_critic_score || 0);
      return {
        id: album.id,
        slug: album.slug,
        type: album.type,
        title: album.title || "Sem título",
        subtitle: album.artist || "",
        src: album.cover_url || "",
        score: score > 0 ? Math.round(score) : null,
      };
    });
  }

  get hasItems() {
    return this.flowItems.length > 0;
  }

  willDestroy() {
    super.willDestroy(...arguments);
    this.destroyEngine?.();
    this.destroyEngine = null;
  }

  @action
  setupStage(element) {
    this.destroyEngine?.();
    if (!element || !this.flowItems.length) {
      return;
    }

    this.destroyEngine = mountCoverFlow(element, {
      items: this.flowItems,
      stageColor: "transparent",
      accent: "#a12fe2",
      captionColor: "#ffffff",
      ariaLabel: "Avaliados recentemente",
      onSelect: (_index, item) => {
        if (!item?.slug) {
          return;
        }
        const routeName =
          item.type === "single" ? "westan-critic.single" : "westan-critic.album";
        this.router.transitionTo(routeName, item.slug);
      },
    });
  }

  <template>
    <section class="westan-critic__section westan-coverflow-section">
      <div class="westan-critic__section-header">
        <h2>Avaliados recentemente</h2>
        <div class="westan-coverflow-section__actions">
          <LinkTo @route="westan-critic.add" class="westan-critic__add-button jelly">
            + Adicionar
          </LinkTo>
        </div>
      </div>

      {{#if this.hasItems}}
        <div class="westan-coverflow-stage" {{didInsert this.setupStage}}></div>
      {{else}}
        <div class="westan-empty">
          Nenhuma avaliação recente ainda. Adicione um álbum ou single para começar!
        </div>
      {{/if}}
    </section>
  </template>
}
