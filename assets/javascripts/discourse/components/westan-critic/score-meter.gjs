import Component from "@glimmer/component";
import ScoreRing from "./score-ring";

export default class ScoreMeter extends Component {
  get score() {
    return Math.round(Number(this.args.score || 0));
  }

  get hasScore() {
    return this.score > 0;
  }

  get countLabel() {
    const count = Number(this.args.count || 0);
    if (!count) {
      return "";
    }
    return count === 1 ? "1 avaliação" : `${count} avaliações`;
  }

  <template>
    {{#if this.hasScore}}
      <div class="westan-score-ring-card">
        <ScoreRing
          @score={{this.score}}
          @label={{@label}}
          @inline={{true}}
          @size="xl"
        />
        <div class="westan-score-ring-card__meta">
          <span class="westan-score-ring-card__label">{{@label}}</span>
          {{#if this.countLabel}}
            <small class="westan-score-ring-card__count">{{this.countLabel}}</small>
          {{/if}}
        </div>
      </div>
    {{/if}}
  </template>
}
