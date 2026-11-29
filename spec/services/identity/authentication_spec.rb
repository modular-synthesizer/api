# frozen_string_literal: true

RSpec.describe Modusynth::Services::Authentication do
  let(:authentication) { described_class.instance }
  let(:accounts) { Modusynth::Models::Account }

  describe 'with an identity access token' do
    it 'creates the projection of the account on its first request' do
      session = authentication.authenticate({}, "Bearer #{identity_token(sub: 'abc', username: 'Ada_Lovelace')}")

      expect(session.account).to be_persisted
      expect(session.account.identity_sub).to eq 'abc'
      expect(session.account.username).to eq 'Ada_Lovelace'
      expect(session.expired?).to be false
    end

    it 'finds the same projection afterwards, and keeps its username in line' do
      first = authentication.authenticate({}, "Bearer #{identity_token(sub: 'abc', username: 'Ada')}")
      second = authentication.authenticate({}, "Bearer #{identity_token(sub: 'abc', username: 'Ada_L')}")

      expect(second.account.id).to eq first.account.id
      expect(accounts.find(first.account.id).username).to eq 'Ada_L'
      expect(accounts.where(identity_sub: 'abc').count).to be 1
    end

    it 'uses a former account linked to the same sub' do
      former = create(:account, username: 'oldname', identity_sub: 'abc')

      session = authentication.authenticate({}, "Bearer #{identity_token(sub: 'abc', username: 'Ada')}")

      expect(session.account.id).to eq former.id
    end

    it 'takes precedence over an auth_token' do
      session = authentication.authenticate({ auth_token: 'whatever' }, "Bearer #{identity_token}")
      expect(session).to be_a Modusynth::Services::Identity::Session
    end

    it 'refuses an invalid token with authorization/invalid' do
      expect { authentication.authenticate({}, 'Bearer not.a.token') }.to raise_error(
        an_instance_of(Modusynth::Exceptions::Unauthorized).and(
          having_attributes(key: 'authorization', error: 'invalid')
        )
      )
    end
  end

  describe 'without an identity access token' do
    it 'still requires the auth_token' do
      expect { authentication.authenticate({}, nil) }.to raise_error(Modusynth::Exceptions::BadRequest)
    end
  end

  describe 'signing in with a username and a password' do
    it 'never matches an identity projection, which has no password' do
      authentication.authenticate({}, "Bearer #{identity_token(username: 'babausse')}")

      expect { Modusynth::Services::Accounts.instance.authenticate('babausse', 'anything') }
        .to raise_error(Modusynth::Exceptions::Unknown)
    end
  end
end
