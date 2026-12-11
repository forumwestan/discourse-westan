# frozen_string_literal: true

# name: discourse-westan
# about: Westan Critic (albums/singles/reviews) for Discourse
# meta_topic_id: 0
# version: 0.2.4
# authors: Westan
# url: https://github.com/forumwestan/discourse-westan
# required_version: 3.2.0

enabled_site_setting :westan_enabled

register_asset "stylesheets/westan/common.scss"
register_asset "stylesheets/westan/critic.scss"

register_svg_icon "star"
register_svg_icon "pen-to-square"
register_svg_icon "xmark"

module ::Westan
  PLUGIN_NAME = "discourse-westan"
end

require_relative "lib/westan/engine"
require_relative "lib/westan/deezer_cover"

after_initialize do
  require_relative "app/models/westan/critic_album"
  require_relative "app/models/westan/critic_review"
  require_relative "app/models/westan/critic_favorite"
  require_relative "app/models/westan/critic_review_vote"
  require_relative "app/serializers/westan/critic_album_serializer"
  require_relative "app/serializers/westan/critic_review_serializer"
  require_relative "app/controllers/westan/critic_albums_controller"
  require_relative "app/controllers/westan/critic_reviews_controller"
  require_relative "app/controllers/westan/deezer_controller"
  require_relative "app/controllers/westan/admin_controller"
  require_relative "app/jobs/scheduled/westan_fill_missing_covers"

  Westan::Engine.routes.draw do
    # Critic
    get    "/critic/albums"                  => "critic_albums#index"
    get    "/critic/albums/:slug"            => "critic_albums#show"
    post   "/critic/albums"                  => "critic_albums#create"
    patch  "/critic/albums/:id"              => "critic_albums#update"
    delete "/critic/albums/:id"              => "critic_albums#destroy"
    post   "/critic/albums/:id/favorite"     => "critic_albums#toggle_favorite"

    get    "/critic/reviews"                 => "critic_reviews#index"
    post   "/critic/reviews"                 => "critic_reviews#create"
    patch  "/critic/reviews/:id"             => "critic_reviews#update"
    delete "/critic/reviews/:id"             => "critic_reviews#destroy"
    post   "/critic/reviews/:id/vote"        => "critic_reviews#vote"

    # Deezer album search for Westan Critic
    get    "/deezer/search-album"            => "deezer#search_album"
  end

  Discourse::Application.routes.prepend do
    # Register direct Discourse routes so the JSON APIs are not swallowed by the
    # app fallback route before the mounted engine gets a chance to answer.
    get    "/westan/critic/albums"           => "westan/critic_albums#index"
    get    "/westan/critic/albums/:slug"     => "westan/critic_albums#show"
    get    "/westan/critic/hero-cards"       => "westan/admin#hero_cards"
    post   "/westan/critic/albums"           => "westan/critic_albums#create"
    patch  "/westan/critic/albums/:id"       => "westan/critic_albums#update"
    delete "/westan/critic/albums/:id"       => "westan/critic_albums#destroy"
    post   "/westan/critic/albums/:id/favorite" => "westan/critic_albums#toggle_favorite"

    get    "/westan/critic/reviews"          => "westan/critic_reviews#index"
    post   "/westan/critic/reviews"          => "westan/critic_reviews#create"
    patch  "/westan/critic/reviews/:id"      => "westan/critic_reviews#update"
    delete "/westan/critic/reviews/:id"      => "westan/critic_reviews#destroy"
    post   "/westan/critic/reviews/:id/vote" => "westan/critic_reviews#vote"

    get    "/westan/deezer/search-album"     => "westan/deezer#search_album"
    patch  "/westan/admin/critic-hero-cards" => "westan/admin#update_hero_cards"
  end

  Discourse::Application.routes.append do
    get "/critic" => "list#latest"
    get "/critic/*path" => "list#latest"
    get "/admin/plugins/westan" => "list#latest"
    get "/admin/plugins/westan/*path" => "list#latest"
  end

  # Extend User with Westan-specific capabilities
  add_to_class(:user, :westan_can_add_critic_album?) do
    return true if staff? || groups.where(name: SiteSetting.westan_critic_editor_group).exists?
    today = Time.zone.now.beginning_of_day..Time.zone.now.end_of_day
    count = ::Westan::CriticAlbum.where(created_by_id: id, created_at: today).count
    count < SiteSetting.westan_critic_daily_quota
  end

  add_to_serializer(:current_user, :westan_is_critic_editor) do
    object.staff? ||
      object.groups.where(name: SiteSetting.westan_critic_editor_group).exists?
  end
end
