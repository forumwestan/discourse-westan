# frozen_string_literal: true

require "cgi"
require "json"
require "net/http"

module Westan
  # Procura no Deezer a capa de um lançamento já cadastrado.
  # Só aceita título e artista iguais: melhor ficar sem capa do que com a capa errada.
  module DeezerCover
    TIMEOUT = 5

    def self.find(title:, artist:, type: "album")
      matches =
        search("#{artist} #{title}").select do |item|
          same?(item["title"], title) && same?(item.dig("artist", "name"), artist) && cover(item)
        end

      best = matches.find { |item| item["record_type"].to_s == type.to_s } || matches.first
      best && cover(best)
    end

    def self.search(query)
      base = SiteSetting.westan_deezer_api_base.presence || "https://api.deezer.com"
      uri = URI("#{base}/search/album?q=#{CGI.escape(query)}&limit=25")

      response =
        Net::HTTP.start(
          uri.host,
          uri.port,
          use_ssl: uri.scheme == "https",
          open_timeout: TIMEOUT,
          read_timeout: TIMEOUT,
        ) { |http| http.get(uri.request_uri) }

      return [] unless response.is_a?(Net::HTTPSuccess)
      Array(JSON.parse(response.body)["data"])
    end

    # Sem imagem, o Deezer devolve nulo ou um endereço genérico com "/cover//".
    def self.cover(item)
      url = item["cover_xl"].presence || item["cover_big"].presence
      url if url&.start_with?("https://") && url.exclude?("/cover//")
    end

    def self.same?(left, right)
      normalize(left) == normalize(right)
    end

    def self.normalize(text)
      text.to_s.unicode_normalize(:nfkc).downcase.squish
    end

    private_class_method :search, :cover, :same?, :normalize
  end
end
