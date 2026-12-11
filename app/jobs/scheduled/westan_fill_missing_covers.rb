# frozen_string_literal: true

module Jobs
  # Itens cadastrados antes do lançamento podem entrar sem capa, porque o Deezer ainda não a publicou.
  class WestanFillMissingCovers < ::Jobs::Scheduled
    every 6.hours

    BATCH_SIZE = 20

    def execute(args = {})
      return if !SiteSetting.westan_enabled || !SiteSetting.westan_critic_enabled

      # Ordem aleatória: um item que nunca é encontrado não bloqueia os outros.
      ::Westan::CriticAlbum.missing_cover.order(Arel.sql("RANDOM()")).limit(BATCH_SIZE).each do |album|
        fill(album)
      end
    end

    private

    def fill(album)
      url = ::Westan::DeezerCover.find(title: album.title, artist: album.artist, type: album.type)
      return if url.blank?

      # Repete a condição para não trocar uma capa definida à mão durante a busca.
      ::Westan::CriticAlbum
        .missing_cover
        .where(id: album.id)
        .update_all(cover_url: url, updated_at: Time.zone.now)
    rescue StandardError => e
      Rails.logger.warn("[westan] capa do item #{album.id} não encontrada: #{e.class} #{e.message}")
    end
  end
end
