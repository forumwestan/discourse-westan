import CriticNavPill from "../components/westan-critic/nav-pill";

<template>
<div class="westan-shell westan-critic-shell">
  <svg class="wc-svg-defs" width="0" height="0" aria-hidden="true" focusable="false">
    <defs>
      <linearGradient id="wc-ring-high" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="40" y2="40">
        <stop offset="0%" stop-color="#A7DEC4" />
        <stop offset="100%" stop-color="#16FF2D" />
      </linearGradient>
      <linearGradient id="wc-ring-mid" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="40" y2="40">
        <stop offset="0%" stop-color="#FFC400" />
        <stop offset="100%" stop-color="#E4D423" />
      </linearGradient>
      <linearGradient id="wc-ring-low" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="40" y2="40">
        <stop offset="0%" stop-color="#FF5416" />
        <stop offset="100%" stop-color="#DEA7A7" />
      </linearGradient>
    </defs>
  </svg>

  <CriticNavPill />
  {{outlet}}
</div>
</template>
