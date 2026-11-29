# frozen_string_literal: true

require 'net/http'
require 'json'
require 'openssl'
require 'base64'

module Modusynth
  module Services
    module Identity
      # The public keys of the identity service, fetched from `<issuer>/.well-known/jwks.json`
      # and kept 5 minutes, as its Cache-Control allows. An unknown `kid` (a key rotation)
      # triggers one early refetch, at most every 30 seconds.
      class Jwks
        include Singleton

        TTL = 300
        MIN_REFETCH_INTERVAL = 30

        # @return [#call] a callable returning the JWKS as a Hash; replaceable in tests.
        attr_writer :fetcher

        def initialize
          @keys = {}
          @fetched_at = nil
          @mutex = Mutex.new
        end

        # @param kid [String] the `kid` of a token header.
        # @return [OpenSSL::PKey::PKey, nil] the Ed25519 public key with this `kid`, if any.
        def key(kid, now: Time.now)
          @mutex.synchronize do
            refresh(now) if stale?(now) || (!@keys.key?(kid) && refetch_allowed?(now))
            @keys[kid]
          end
        end

        # Forgets the cached keys; used by tests.
        def reset!
          @mutex.synchronize do
            @keys = {}
            @fetched_at = nil
          end
        end

        private

        def stale?(now)
          @fetched_at.nil? || now - @fetched_at >= TTL
        end

        def refetch_allowed?(now)
          @fetched_at.nil? || now - @fetched_at >= MIN_REFETCH_INTERVAL
        end

        def refresh(now)
          @fetched_at = now
          @keys = parse(fetcher.call)
        rescue StandardError => e
          warn "[identity] JWKS fetch failed: #{e.class}: #{e.message}"
        end

        # Keeps only the Ed25519 signing keys, indexed by `kid`.
        def parse(jwks)
          Array(jwks['keys']).each_with_object({}) do |jwk, keys|
            next unless jwk['kty'] == 'OKP' && jwk['crv'] == 'Ed25519' && jwk['kid'].is_a?(String)

            raw = Base64.urlsafe_decode64(jwk['x'].to_s)
            keys[jwk['kid']] = OpenSSL::PKey.new_raw_public_key('ED25519', raw)
          rescue ArgumentError, OpenSSL::PKey::PKeyError
            next
          end
        end

        def fetcher
          @fetcher ||= lambda do
            uri = URI("#{AccessTokens.issuer}/.well-known/jwks.json")
            response = Net::HTTP.get_response(uri)
            raise "HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)

            JSON.parse(response.body)
          end
        end
      end
    end
  end
end
