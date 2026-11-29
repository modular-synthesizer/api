# frozen_string_literal: true

RSpec.describe Modusynth::Services::Identity::Jwks do
  let(:jwks) { described_class.instance }
  let(:now) { Time.now }
  let(:fetches) { [] }
  let(:other_key) { OpenSSL::PKey.generate_key('ED25519') }

  def serve(*jwk_list)
    jwks.fetcher = lambda do
      fetches << :fetch
      { 'keys' => jwk_list }
    end
  end

  it 'keeps the keys 5 minutes' do
    serve(IdentityTokens.jwk)
    expect(jwks.key('test-key', now:)).not_to be_nil
    jwks.key('test-key', now: now + 299)
    expect(fetches.size).to be 1
    jwks.key('test-key', now: now + 300)
    expect(fetches.size).to be 2
  end

  it 'fetches again for an unknown key id, at most every 30 seconds' do
    serve(IdentityTokens.jwk)
    jwks.key('test-key', now:)
    serve(IdentityTokens.jwk, IdentityTokens.jwk(other_key, kid: 'rotated'))

    expect(jwks.key('rotated', now: now + 10)).to be_nil
    expect(fetches.size).to be 1
    expect(jwks.key('rotated', now: now + 30)).not_to be_nil
    expect(fetches.size).to be 2
  end

  it 'ignores keys that are not Ed25519' do
    serve(IdentityTokens.jwk.merge('crv' => 'P-256'), IdentityTokens.jwk.merge('kid' => 'good'))
    expect(jwks.key('test-key', now:)).to be_nil
    expect(jwks.key('good', now:)).not_to be_nil
  end

  it 'knows no key when the identity service is unreachable' do
    jwks.fetcher = -> { raise 'connection refused' }
    expect(jwks.key('test-key', now:)).to be_nil
  end
end
