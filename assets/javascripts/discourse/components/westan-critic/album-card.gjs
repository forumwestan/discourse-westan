import Component from "@glimmer/component";
import { LinkTo } from "@ember/routing";
import ScoreRing from "./score-ring";

export default class AlbumCard extends Component {
  get routeName() {
    return this.args.album?.type === "single"
      ? "westan-critic.single"
      : "westan-critic.album";
  }

  get primaryScore() {
    const userScore = Number(this.args.album?.avg_user_score || 0);
    if (userScore > 0) {
      return userScore;
    }
    const criticScore = Number(this.args.album?.avg_critic_score || 0);
    return criticScore > 0 ? criticScore : null;
  }

  get primaryScoreLabel() {
    const userScore = Number(this.args.album?.avg_user_score || 0);
    return userScore > 0 ? "Nota dos usuários" : "Nota da crítica";
  }

  <template>
    <LinkTo @route={{this.routeName}} @model={{@album.slug}} class="westan-card westan-album-card">
      <div class="westan-album-card__cover">
        {{#if @album.cover_url}}
          <img src={{@album.cover_url}} alt={{@album.title}} loading="lazy" />
        {{else}}
          <span>{{@album.title}}</span>
        {{/if}}
        {{#if this.primaryScore}}
          <ScoreRing @score={{this.primaryScore}} @label={{this.primaryScoreLabel}} />
        {{/if}}
      </div>
      <div class="westan-album-card__info">
        <div class="westan-card__title">{{@album.title}}</div>
        <div class="westan-card__meta">{{@album.artist}}</div>
      </div>
    </LinkTo>
  </template>
}
