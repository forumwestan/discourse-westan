import MyReviewsView from "../../components/westan-critic/my-reviews-view";

<template>
  <MyReviewsView
    @reviews={{@model.reviews}}
    @username={{@model.username}}
    @displayName={{@model.displayName}}
  />
</template>
