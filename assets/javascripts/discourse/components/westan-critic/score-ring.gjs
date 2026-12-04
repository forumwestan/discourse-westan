import Component from "@glimmer/component";

const RING_RADIUS = 16;
const RING_CIRCUMFERENCE = Number((2 * Math.PI * RING_RADIUS).toFixed(2));

export default class ScoreRing extends Component {
  get numericScore() {
    const raw = this.args.score;
    if (raw === null || raw === undefined || raw === "") {
      return null;
    }
    const n = Number(raw);
    return Number.isFinite(n) && n > 0 ? Math.round(n) : null;
  }

  get hasScore() {
    return this.numericScore !== null;
  }

  get tone() {
    const n = this.numericScore;
    if (n === null) {
      return "mid";
    }
    if (n >= 70) {
      return "high";
    }
    if (n >= 50) {
      return "mid";
    }
    return "low";
  }

  get dashArray() {
    return RING_CIRCUMFERENCE;
  }

  get dashOffset() {
    const pct = Math.max(0, Math.min(100, this.numericScore || 0));
    return Number((RING_CIRCUMFERENCE * (1 - pct / 100)).toFixed(2));
  }

  get gradientRef() {
    return `url(#wc-ring-${this.tone})`;
  }

  get sizeClass() {
    if (this.args.size === "sm") {
      return "wc-score-ring--sm";
    }
    if (this.args.size === "lg") {
      return "wc-score-ring--lg";
    }
    if (this.args.size === "xl") {
      return "wc-score-ring--xl";
    }
    return "";
  }

  get positionClass() {
    return this.args.inline ? "wc-score-ring--inline" : "";
  }

  get ariaLabel() {
    const prefix = this.args.label ? `${this.args.label}: ` : "Nota ";
    return `${prefix}${this.numericScore}`;
  }

  <template>
    {{#if this.hasScore}}
      <span
        class="wc-score-ring is-{{this.tone}} {{this.sizeClass}} {{this.positionClass}}"
        aria-label={{this.ariaLabel}}
        title={{this.ariaLabel}}
      >
        <svg viewBox="0 0 40 40" aria-hidden="true">
          <circle class="wc-score-ring__track" cx="20" cy="20" r="16" />
          <circle
            class="wc-score-ring__arc"
            cx="20"
            cy="20"
            r="16"
            stroke={{this.gradientRef}}
            stroke-dasharray={{this.dashArray}}
            stroke-dashoffset={{this.dashOffset}}
          />
        </svg>
        <span class="wc-score-ring__val">{{this.numericScore}}</span>
      </span>
    {{/if}}
  </template>
}
