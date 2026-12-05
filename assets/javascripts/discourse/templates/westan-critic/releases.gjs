import { i18n } from "discourse-i18n";
import TopAlbumList from "../../components/westan-critic/top-album-list";

<template>
<section class="westan-critic__section">
  <h1 class="westan-title">{{i18n "westan.critic.nav.releases"}}</h1>
  <TopAlbumList @albums={{@model.albums}} />
</section>
</template>
