# frozen_string_literal: true

require 'openssl'
require 'base64'
require 'json'

# Access tokens as the identity service issues them, signed with a key generated for the
# test run; the JWKS fetcher is replaced so that no request leaves the process.
module IdentityTokens
  ISSUER = 'https://identity.test'
  AUDIENCE = 'synple'
  KID = 'test-key'

  def self.key
    @key ||= OpenSSL::PKey.generate_key('ED25519')
  end

  def self.jwk(key = self.key, kid: KID)
    { 'kty' => 'OKP', 'crv' => 'Ed25519', 'kid' => kid, 'alg' => 'EdDSA', 'use' => 'sig',
      'x' => Base64.urlsafe_encode64(key.raw_public_key, padding: false) }
  end

  def self.encode(hash)
    Base64.urlsafe_encode64(JSON.generate(hash), padding: false)
  end

  def identity_token(sub: 'sub-1', username: 'Ada', permissions: [], sid: 'sid-1',
                     exp: Time.now.to_i + 300, iss: ISSUER, aud: AUDIENCE,
                     header: {}, key: IdentityTokens.key, claims: {})
    head = { 'alg' => 'EdDSA', 'typ' => 'at+jwt', 'kid' => KID }.merge(header)
    payload = { 'iss' => iss, 'aud' => aud, 'sub' => sub, 'username' => username, 'sid' => sid,
                'jti' => 'jti-1', 'permissions' => permissions, 'iat' => Time.now.to_i, 'exp' => exp }
              .merge(claims)
    signing_input = "#{IdentityTokens.encode(head)}.#{IdentityTokens.encode(payload)}"
    signature = Base64.urlsafe_encode64(key.sign(nil, signing_input), padding: false)
    "#{signing_input}.#{signature}"
  end

  def bearer(token)
    { 'HTTP_AUTHORIZATION' => "Bearer #{token}" }
  end
end

RSpec.configure do |config|
  config.include IdentityTokens

  config.before(:each) do
    ENV['IDENTITY_ISSUER'] = IdentityTokens::ISSUER
    ENV['IDENTITY_AUDIENCE'] = IdentityTokens::AUDIENCE
    jwks = Modusynth::Services::Identity::Jwks.instance
    jwks.reset!
    jwks.fetcher = -> { { 'keys' => [IdentityTokens.jwk] } }
  end
end
