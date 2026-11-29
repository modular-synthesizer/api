# frozen_string_literal: true

RSpec.describe 'Identity access tokens on any protected route' do
  def app
    Modusynth::Controllers::Accounts
  end

  describe 'an invalid access token' do
    before { get '/own', {}, bearer('not.a.token') }

    it 'returns 401 with authorization/invalid, for the client to renew its token' do
      expect(last_response.status).to be 401
      expect(last_response.body).to include_json(key: 'authorization', message: 'invalid')
      expect(last_response.headers['WWW-Authenticate']).to eq 'Bearer error="invalid_token"'
    end
  end

  describe 'an expired access token' do
    before { get '/own', {}, bearer(identity_token(exp: Time.now.to_i - 1)) }

    it 'returns 401' do
      expect(last_response.status).to be 401
    end
  end

  describe 'a CORS preflight' do
    before { options '/own' }

    it 'lets browsers send the Authorization header' do
      expect(last_response.headers['Access-Control-Allow-Headers']).to include 'Authorization'
    end
  end
end
