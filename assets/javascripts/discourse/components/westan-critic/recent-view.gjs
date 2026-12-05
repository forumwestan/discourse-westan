import Component from "@glimmer/component";
import { action } from "@ember/object";
import { on } from "@ember/modifier";
import { tracked } from "@glimmer/tracking";
import { i18n } from "discourse-i18n";
import AlbumCard from "./album-card";

export default class RecentView extends Component {
  @tracked query = "";

  get filteredAlbums() {
    const albums = this.args.albums || [];
    const q = this.query.trim().toLowerCase();
    if (!q) {
      return albums;
    }
    return albums.filter(
      (item) =>
        (item.title || "").toLowerCase().includes(q) ||
        (item.artist || "").toLowerCase().includes(q)
    );
  }

  @action
  updateQuery(event) {
    this.query = event.target.value;
  }

  <template>
    <section class="westan-critic__section">
      <div class="westan-critic__recent-head">
        <h1 class="westan-title">{{i18n "westan.critic.nav.recent"}}</h1>
        <div class="westan-critic__recent-search">
          <input
            type="search"
            placeholder="Pesquisar álbum ou faixa…"
            aria-label="Pesquisar álbum ou faixa já adicionado"
            value={{this.query}}
            {{on "input" this.updateQuery}}
          />
        </div>
      </div>

      {{#if this.filteredAlbums.length}}
        <div class="westan-grid westan-grid--critic">
          {{#each this.filteredAlbums key="id" as |album|}}
            <AlbumCard @album={{album}} />
          {{/each}}
        </div>
      {{else}}
        <div class="westan-empty">
          {{if this.query "Nenhum álbum ou faixa encontrado para essa busca." "Nenhum item adicionado ainda."}}
        </div>
      {{/if}}
    </section>
  </template>
}
