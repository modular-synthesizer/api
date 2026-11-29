# frozen_string_literal: true

require 'json'
require 'base64'

module Modusynth
  module Services
    module Identity
      # Verifies the access tokens of the identity service: compact JWS signed with EdDSA
      # (Ed25519), `typ` `at+jwt`, from the configured issuer and audience, unexpired. Only
      # EdDSA is accepted, whatever the header says: no algorithm is negotiated.
      #
      # Configuration: IDENTITY_ISSUER (e.g. https://identity.synple.app; unset, every access
      # token is refused) and IDENTITY_AUDIENCE (default `synple`).
      class AccessTokens
        include Singleton

        ALGORITHM = 'EdDSA'
        TYPE = 'at+jwt'

        def self.issuer
          ENV.fetch('IDENTITY_ISSUER', '').chomp('/')
        end

        def self.audience
          ENV.fetch('IDENTITY_AUDIENCE', 'synple')
        end

        # @param token [String] the bearer token of the request.
        # @return [Hash, nil] the claims (string keys) of a valid access token, nil otherwise.
        def verify(token, now: Time.now)
          return nil if self.class.issuer.empty?

          claims = signed_claims(token, now)
          claims if claims.is_a?(Hash) && for_us?(claims, now) && well_formed?(claims)
        end

        private

        # The payload of a token whose header and EdDSA signature are valid, or nil.
        def signed_claims(token, now)
          header_b64, payload_b64, signature_b64 = split(token)
          return nil if header_b64.nil?

          key = signing_key(decode_json(header_b64), now)
          signature = decode(signature_b64)
          return nil if key.nil? || signature.nil?

          decode_json(payload_b64) if key.verify(nil, signature, "#{header_b64}.#{payload_b64}")
        rescue OpenSSL::PKey::PKeyError
          nil
        end

        # The public key named by a header that declares an EdDSA access token, or nil.
        def signing_key(header, now)
          return nil unless header.is_a?(Hash) && header['alg'] == ALGORITHM && header['typ'] == TYPE

          Jwks.instance.key(header['kid'], now:)
        end

        # Issued by the configured identity service, for this audience, and unexpired.
        def for_us?(claims, now)
          claims['iss'] == self.class.issuer &&
            Array(claims['aud']).include?(self.class.audience) &&
            claims['exp'].is_a?(Integer) && now.to_i < claims['exp']
        end

        def well_formed?(claims)
          %w[sub sid username].all? { |name| claims[name].is_a?(String) && !claims[name].empty? } &&
            claims['permissions'].is_a?(Array) && claims['permissions'].all?(String)
        end

        def split(token)
          parts = token.to_s.split('.', -1)
          parts.size == 3 && parts.none?(&:empty?) ? parts : [nil, nil, nil]
        end

        def decode(segment)
          Base64.urlsafe_decode64(segment)
        rescue ArgumentError
          nil
        end

        def decode_json(segment)
          raw = decode(segment)
          raw.nil? ? nil : JSON.parse(raw)
        rescue JSON::ParserError
          nil
        end
      end
    end
  end
end
