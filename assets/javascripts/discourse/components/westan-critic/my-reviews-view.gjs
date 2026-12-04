import Component from "@glimmer/component";
import { action } from "@ember/object";
import { on } from "@ember/modifier";
import { tracked } from "@glimmer/tracking";
import ArtistFolderCard from "./artist-folder-card";
import ArtistBottomSheet from "./artist-bottom-sheet";

function formatArtistMeta(albumCount, singleCount) {
  const parts = [];
  if (albumCount > 0) {
    parts.push(albumCount === 1 ? "1 álbum" : `${albumCount} álbuns`);
  }
  if (singleCount > 0) {
    parts.push(singleCount === 1 ? "1 single" : `${singleCount} singles`);
  }
  return parts.join(" · ") || "0 itens";
}

export default class MyReviewsView extends Component {
  @tracked selectedArtistKey = null;
  @tracked filterQuery = "";
  lastTriggerEl = null;

  get userLabel() {
    return this.args.displayName || this.args.username || "";
  }

  get reviews() {
    return this.args.reviews || [];
  }

  get totalAlbums() {
    return this.reviews.filter((r) => r.album_type !== "single").length;
  }

  get totalSingles() {
    return this.reviews.filter((r) => r.album_type === "single").length;
  }

  get artistWord() {
    return this.artistFolders.length === 1 ? "artista" : "artistas";
  }

  get albumWord() {
    return this.totalAlbums === 1 ? "álbum" : "álbuns";
  }

  get singleWord() {
    return this.totalSingles === 1 ? "single" : "singles";
  }

  get artistFolders() {
    const groups = new Map();

    for (const review of this.reviews) {
      const artist = (review.album_artist || "Artista desconhecido").trim() || "Artista desconhecido";
      const key = artist.toLowerCase();
      if (!groups.has(key)) {
        groups.set(key, {
          key,
          artist,
          items: [],
          albumCount: 0,
          singleCount: 0,
          scoreSum: 0,
          scoreCount: 0,
          latestAt: 0,
        });
      }
      const entry = groups.get(key);
      entry.items.push(review);
      if (review.album_type === "single") {
        entry.singleCount++;
      } else {
        entry.albumCount++;
      }
      const s = Number(review.score || 0);
      if (Number.isFinite(s) && s > 0) {
        entry.scoreSum += s;
        entry.scoreCount++;
      }
      const ts = review.created_at ? Date.parse(review.created_at) : 0;
      if (Number.isFinite(ts) && ts > entry.latestAt) {
        entry.latestAt = ts;
      }
    }

    return [...groups.values()]
      .map((g) => ({
        key: g.key,
        artist: g.artist,
        items: g.items,
        albumCount: g.albumCount,
        singleCount: g.singleCount,
        avgScore: g.scoreCount > 0 ? Math.round(g.scoreSum / g.scoreCount) : null,
        metaLabel: formatArtistMeta(g.albumCount, g.singleCount),
        latestAt: g.latestAt,
      }))
      .sort((a, b) => {
        if (b.items.length !== a.items.length) {
          return b.items.length - a.items.length;
        }
        return b.latestAt - a.latestAt;
      });
  }

  get showSearch() {
    return this.artistFolders.length > 6;
  }

  get visibleFolders() {
    const q = this.filterQuery.trim().toLowerCase();
    if (!q) {
      return this.artistFolders;
    }
    return this.artistFolders.filter(
      (folder) =>
        folder.artist.toLowerCase().includes(q) ||
        folder.items.some((r) => (r.album_title || "").toLowerCase().includes(q))
    );
  }

  get selectedFolder() {
    if (!this.selectedArtistKey) {
      return null;
    }
    return this.artistFolders.find((f) => f.key === this.selectedArtistKey) || null;
  }

  @action
  updateFilterQuery(event) {
    this.filterQuery = event.target.value;
  }

  @action
  openFolder(folder, triggerEl) {
    this.lastTriggerEl = triggerEl || null;
    this.selectedArtistKey = folder?.key || null;
  }

  @action
  closeSheet() {
    this.selectedArtistKey = null;
    requestAnimationFrame(() => {
      this.lastTriggerEl?.focus?.({ preventScroll: true });
      this.lastTriggerEl = null;
    });
  }

  <template>
    <section class="westan-critic__section westan-my-reviews">
      <div class="westan-my-reviews__header">
        <div>
          <h1 class="westan-title">Avaliações de {{this.userLabel}}</h1>
          <div class="westan-my-reviews__stats">
            <span><strong>{{this.artistFolders.length}}</strong> {{this.artistWord}}</span>
            <span class="westan-my-reviews__dot" aria-hidden="true">·</span>
            <span><strong>{{this.totalAlbums}}</strong> {{this.albumWord}}</span>
            <span class="westan-my-reviews__dot" aria-hidden="true">·</span>
            <span><strong>{{this.totalSingles}}</strong> {{this.singleWord}}</span>
          </div>
        </div>

        {{#if this.showSearch}}
          <div class="westan-my-reviews__search">
            <input
              type="search"
              placeholder="Filtrar artista ou lançamento…"
              aria-label="Filtrar artista ou lançamento"
              value={{this.filterQuery}}
              {{on "input" this.updateFilterQuery}}
            />
          </div>
        {{/if}}
      </div>

      {{#if this.visibleFolders.length}}
        <div class="westan-artist-folders" role="list" aria-label="Pastas de artistas">
          {{#each this.visibleFolders key="key" as |folder index|}}
            <div class="westan-artist-folders__cell" role="listitem">
              <ArtistFolderCard
                @folder={{folder}}
                @index={{index}}
                @onOpen={{this.openFolder}}
              />
            </div>
          {{/each}}
        </div>
      {{else}}
        <div class="westan-empty">
          {{if this.filterQuery "Nenhum artista encontrado para essa busca." "Nenhuma avaliação ainda."}}
        </div>
      {{/if}}

      {{#if this.selectedFolder}}
        <ArtistBottomSheet
          @folder={{this.selectedFolder}}
          @onClose={{this.closeSheet}}
        />
      {{/if}}
    </section>
  </template>
}
