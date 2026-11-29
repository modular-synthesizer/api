# frozen_string_literal: true

RSpec.describe Modusynth::Services::Identity::AccessTokens do
  let(:tokens) { described_class.instance }

  it 'returns the claims of a valid access token' do
    claims = tokens.verify(identity_token(sub: 'abc', username: 'Ada', permissions: ['synthesizers:read']))
    expect(claims).to include('sub' => 'abc', 'username' => 'Ada', 'permissions' => ['synthesizers:read'])
  end

  it 'accepts an audience given as a list' do
    expect(tokens.verify(identity_token(aud: %w[other synple]))).not_to be_nil
  end

  {
    'an expired token' => { exp: Time.now.to_i - 1 },
    'another issuer' => { iss: 'https://preview.identity.test' },
    'another audience' => { aud: 'other' },
    'another type' => { header: { 'typ' => 'JWT' } },
    'another algorithm in the header' => { header: { 'alg' => 'HS256' } },
    'an unknown key id' => { header: { 'kid' => 'unknown' } },
    'another signing key' => { key: OpenSSL::PKey.generate_key('ED25519') },
    'no username' => { claims: { 'username' => nil } },
    'no session id' => { claims: { 'sid' => '' } },
    'permissions that are not a list of strings' => { claims: { 'permissions' => 'synthesizers:read' } }
  }.each do |name, options|
    it "refuses #{name}" do
      expect(tokens.verify(identity_token(**options))).to be_nil
    end
  end

  it 'refuses a token whose payload was changed' do
    header, _, signature = identity_token.split('.')
    forged = IdentityTokens.encode('iss' => IdentityTokens::ISSUER, 'aud' => 'synple', 'sub' => 'admin',
                                   'username' => 'x', 'sid' => 's', 'permissions' => ['roles:manage'],
                                   'exp' => Time.now.to_i + 300)
    expect(tokens.verify("#{header}.#{forged}.#{signature}")).to be_nil
  end

  it 'refuses malformed tokens' do
    ['', 'abc', 'a.b', 'a.b.c', 'a..c', "#{identity_token}.extra"].each do |token|
      expect(tokens.verify(token)).to be_nil
    end
  end

  it 'refuses every token while no issuer is configured' do
    token = identity_token
    ENV['IDENTITY_ISSUER'] = ''
    expect(tokens.verify(token)).to be_nil
  end
end
