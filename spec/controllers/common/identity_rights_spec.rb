# frozen_string_literal: true

RSpec.describe 'Rights of callers authenticated by identity' do
  let(:member) { %w[synthesizers:read synthesizers:write generators:read blueprints:read members:search] }

  def forbidden?
    last_response.status == 403 &&
      JSON.parse(last_response.body) == { 'key' => 'authorization', 'message' => 'forbidden' }
  end

  describe 'synthesizers' do
    def app
      Modusynth::Controllers::Synthesizers
    end

    it 'creates and lists the synthesizers of the caller with synthesizers:read and :write' do
      token = identity_token(sub: 'ada', username: 'Ada', permissions: member)
      post '/', { name: 'my synth' }.to_json, bearer(token)
      expect(last_response.status).to be 201

      get '/', {}, bearer(token)
      expect(last_response.status).to be 200
      expect(JSON.parse(last_response.body).map { |s| s['name'] }).to eq ['my synth']
    end

    it 'shows the synthesizers of a former account linked to the caller' do
      former = create(:babausse, identity_sub: 'ada')
      Modusynth::Services::Synthesizers.instance.create(name: 'old synth', account: former)

      get '/', {}, bearer(identity_token(sub: 'ada', username: 'Babausse', permissions: member))

      expect(JSON.parse(last_response.body).map { |s| s['name'] }).to eq ['old synth']
      expect(JSON.parse(last_response.body).first['members'].first['username']).to eq 'Babausse'
    end

    it 'refuses a caller without the permission' do
      get '/', {}, bearer(identity_token(permissions: ['synthesizers:write']))
      expect(forbidden?).to be true
    end
  end

  describe 'account search, to invite members' do
    def app
      Modusynth::Controllers::Accounts
    end

    it 'needs members:search' do
      get '/search', { query: 'Ada' }, bearer(identity_token(permissions: ['members:search']))
      expect(last_response.status).to be 200

      get '/search', { query: 'Ada' }, bearer(identity_token(permissions: ['accounts:read']))
      expect(forbidden?).to be true
    end

    it 'finds identity accounts by their username' do
      get '/search', { query: 'Ada_L' }, bearer(identity_token(sub: 'ada', username: 'Ada_Lovelace', permissions: member))

      expect(JSON.parse(last_response.body).map { |a| a['username'] }).to eq ['Ada_Lovelace']
    end
  end

  describe 'routes identity now administers' do
    def app
      Modusynth::Controllers::Groups
    end

    it 'are refused whatever the permissions' do
      get '/', {}, bearer(identity_token(permissions: %w[roles:manage roles:read accounts:read groups:read]))
      expect(forbidden?).to be true
    end
  end

  describe 'experimental blueprints' do
    def app
      Modusynth::Controllers::Blueprints::Blueprints
    end

    let!(:category) { create(:dopefun) }
    let!(:stable) { create(:VCA, category:, experimental: false) }
    let!(:experimental) { create(:VCA, name: 'Lab', category:, experimental: true) }

    def names(permissions)
      get '/', {}, bearer(identity_token(permissions:))
      JSON.parse(last_response.body).map { |b| b['id'] }
    end

    it 'are listed only with blueprints:experimental' do
      expect(names(['blueprints:read'])).to eq [stable.id.to_s]
      expect(names(%w[blueprints:read blueprints:experimental])).to contain_exactly(stable.id.to_s, experimental.id.to_s)
    end
  end
end
