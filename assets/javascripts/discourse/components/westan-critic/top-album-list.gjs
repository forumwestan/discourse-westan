import Component from "@glimmer/component";
import { LinkTo } from "@ember/routing";
import ScoreRing from "./score-ring";

export default class TopAlbumList extends Component {
  get rows() {
    return (this.args.albums || []).map((album, idx) => {
      const userScore = Number(album.avg_user_score || 0);
      const criticScore = Number(album.avg_critic_score || 0);
      const score = userScore > 0 ? userScore : criticScore > 0 ? criticScore : null;
      const count = Number(album.user_review_count || 0);
      return {
        ...album,
        rank: idx + 1,
        rankClass: idx < 3 ? "is-podium" : "",
        routeName:
          album.type === "single" ? "westan-critic.single" : "westan-critic.album",
        score,
        countLabel:
          count > 0 ? (count === 1 ? "1 avaliação" : `${count} avaliações`) : "",
      };
    });
  }

  <template>
    {{#if this.rows.length}}
      <ol class="westan-top-list">
        {{#each this.rows key="id" as |item|}}
          <li>
            <LinkTo
              @route={{item.routeName}}
              @model={{item.slug}}
              class="westan-top-list__row"
            >
              <span class="westan-top-list__rank {{item.rankClass}}">{{item.rank}}</span>

              <div class="westan-top-list__cover">
                {{#if item.cover_url}}
                  <img src={{item.cover_url}} alt={{item.title}} loading="lazy" />
                {{else}}
                  <span>{{item.title}}</span>
                {{/if}}
              </div>

              <div class="westan-top-list__info">
                <strong>{{item.title}}</strong>
                <span>
                  {{item.artist}}{{#if item.countLabel}} · {{item.countLabel}}{{/if}}
                </span>
              </div>

              {{#if item.score}}
                <div class="westan-top-list__score">
                  <ScoreRing @score={{item.score}} @label="Nota dos usuários" @inline={{true}} />
                </div>
              {{/if}}
            </LinkTo>
          </li>
        {{/each}}
      </ol>
    {{else}}
      <div class="westan-empty">Nenhum álbum avaliado ainda.</div>
    {{/if}}
  </template>
}
