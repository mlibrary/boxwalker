# frozen_string_literal: true

require "net/http"

module Solr
  class BuildSuggest
    def self.call
      base_uri = ENV.fetch("SOLR_URL", Blacklight.default_index.connection.base_uri).to_s.chomp("/")
      uri = URI("#{base_uri}/suggest?suggest.build=true")

      headers = { "Accept" => "application/json" }
      if uri.user
        credentials = "#{URI.decode_www_form_component(uri.user)}:#{URI.decode_www_form_component(uri.password.to_s)}"
        headers["Authorization"] = "Basic #{[ credentials ].pack('m0')}"
      end

      ::Net::HTTP.start(uri.host, uri.port) do |http|
        http.read_timeout = 600
        # request_uri keeps the query string; uri.path alone would drop
        # suggest.build=true and Solr would not rebuild anything.
        response = http.request_get(uri.request_uri, headers)
        response.value # raises exception if not 2XX status
        puts response.body
      end
    end
  end
end
