RSpec.describe 'PUT /:id' do
  def app
    Modusynth::Controllers::Synthesizers
  end

  let!(:account) { create(:random_admin) }
  let!(:session) { create(:session, account:) }
  let!(:synthesizer) do
    Modusynth::Services::Synthesizers.instance.create(
      account:, name: 'test synth'
    )
  end
  let!(:membership) { synthesizer.memberships.first }

  describe 'Nominal case' do
    describe 'When nothing is updated' do
      before do
        put("/#{synthesizer.id}", { auth_token: session.token })
      end
      it 'Returns a 200 (OK) status code' do
        expect(last_response.status).to be 200
      end
      it 'Returns the correct body' do
        expect(last_response.body).to include_json(
          name: 'test synth',
          voices: 1,
          scale: 1.0, x: 0, y: 0
        )
      end
      describe 'The updated synthesizer' do
        before do
          synthesizer.reload
        end
        it 'Has the correct name' do
          expect(synthesizer.name).to eq 'test synth'
        end
        it 'Has the correct X coordinate' do
          expect(membership.x).to be 0
        end
        it 'Has the correct Y coordinate' do
          expect(membership.y).to be 0
        end
        it 'Has the correct scale' do
          expect(membership.scale).to be 1.0
        end
        it 'Has the correct number of polyphony voices' do
          expect(synthesizer.voices).to be 1
        end
      end
    end
  end

  describe 'Alternative cases' do
    describe 'When updating the name' do
      before do
        put "/#{synthesizer.id}", {
          auth_token: session.token,
          name: 'new name'
        }
      end
      it 'Returns a 200 (OK) status code' do
        expect(last_response.status).to be 200
      end
      it 'Returns the correct body' do
        expect(last_response.body).to include_json(name: 'new name')
      end
      it 'Has updated the name correctly' do
        synthesizer.reload
        expect(synthesizer.name).to eq 'new name'
      end
    end
    describe 'When updating the X coordinate' do
      before do
        put "/#{synthesizer.id}", { auth_token: session.token, x: 100 }
      end
      it 'Returns a 200 (OK) status code' do
        expect(last_response.status).to be 200
      end
      it 'Returns the correct body' do
        expect(last_response.body).to include_json(x: 100)
      end
      it 'Has updated the name correctly' do
        membership.reload
        expect(membership.x).to be 100
      end
    end
    describe 'When updating the Y coordinate' do
      before do
        put "/#{synthesizer.id}", { auth_token: session.token, y: 100 }
      end
      it 'Returns a 200 (OK) status code' do
        expect(last_response.status).to be 200
      end
      it 'Returns the correct body' do
        expect(last_response.body).to include_json(y: 100)
      end
      it 'Has updated the name correctly' do
        membership.reload
        expect(membership.y).to be 100
      end
    end
    describe 'When updating the scale' do
      before do
        put "/#{synthesizer.id}", { auth_token: session.token, scale: 2 }
      end
      it 'Returns a 200 (OK) status code' do
        expect(last_response.status).to be 200
      end
      it 'Returns the correct body' do
        expect(last_response.body).to include_json(scale: 2.0)
      end
      it 'Has updated the name correctly' do
        membership.reload
        expect(membership.scale).to be 2.0
      end
    end
    describe 'When updating the number of polyphony voices' do
      before do
        put "/#{synthesizer.id}", { auth_token: session.token, voices: 64 }
      end
      it 'Returns a 200 (OK) status code' do
        expect(last_response.status).to be 200
      end
      it 'Returns the correct body' do
        expect(last_response.body).to include_json(voices: 64)
      end
      it 'Has updated the name correctly' do
        synthesizer.reload
        expect(synthesizer.voices).to be 64
      end
    end
    describe 'When updating the sample rate' do
      before do
        put "/#{synthesizer.id}", { auth_token: session.token, sample_rate: 48_000 }
      end
      it 'Returns a 200 (OK) status code' do
        expect(last_response.status).to be 200
      end
      it 'Returns the correct body' do
        expect(last_response.body).to include_json(sample_rate: 48_000)
      end
      it 'Has updated the name correctly' do
        synthesizer.reload
        expect(synthesizer.sample_rate).to be 48_000
      end
    end
  end

  describe 'Error cases' do
    describe 'When the synthesizer is not found' do
      before do
        put '/unknown', { auth_token: session.token }
      end
      it 'Returns a 400 (Bad Request) status code' do
        expect(last_response.status).to be 404
      end
      it 'Returns the correct body' do
        expect(last_response.body).to include_json(
          key: 'synthesizer_id', message: 'unknown'
        )
      end
    end
    describe 'When the name is nil' do
      before do
        put "/#{synthesizer.id}", { auth_token: session.token, name: nil }
      end
      it 'Returns a 400 (Bad Request) status code' do
        expect(last_response.status).to be 400
      end
      it 'Returns the correct body' do
        expect(last_response.body).to include_json(
          key: 'name', message: 'required'
        )
      end
      it 'Has not updated the name of the synthesizer' do
        synthesizer.reload
        expect(synthesizer.name).to eq 'test synth'
      end
    end
    describe 'When the name is too short' do
      before do
        put "/#{synthesizer.id}", { auth_token: session.token, name: 'a' }
      end
      it 'Returns a 400 (Bad Request) status code' do
        expect(last_response.status).to be 400
      end
      it 'Returns the correct body' do
        expect(last_response.body).to include_json(
          key: 'name', message: 'length'
        )
      end
      it 'Has not updated the name of the synthesizer' do
        synthesizer.reload
        expect(synthesizer.name).to eq 'test synth'
      end
    end
    describe 'When the scale is too low' do
      before do
        put "/#{synthesizer.id}", { auth_token: session.token, scale: 0 }
      end
      it 'Returns a 400 (Bad Request) status code' do
        expect(last_response.status).to be 400
      end
      it 'Returns the correct body' do
        expect(last_response.body).to include_json(
          key: 'scale', message: 'value'
        )
      end
      it 'Has not updated the scale of the synthesizer' do
        membership.reload
        expect(membership.scale).to be 1.0
      end
    end
    describe 'When the number of voices is too low' do
      before do
        put "/#{synthesizer.id}", { auth_token: session.token, voices: 0 }
      end
      it 'Returns a 400 (Bad Request) status code' do
        expect(last_response.status).to be 400
      end
      it 'Returns the correct body' do
        expect(last_response.body).to include_json(
          key: 'voices', message: 'value'
        )
      end
      it 'Has not updated the scale of the synthesizer' do
        synthesizer.reload
        expect(synthesizer.voices).to be 1
      end
    end
    describe 'When the number of voices is too high' do
      before do
        put "/#{synthesizer.id}", { auth_token: session.token, voices: 257 }
      end
      it 'Returns a 400 (Bad Request) status code' do
        expect(last_response.status).to be 400
      end
      it 'Returns the correct body' do
        expect(last_response.body).to include_json(
          key: 'voices', message: 'value'
        )
      end
      it 'Has not updated the scale of the synthesizer' do
        synthesizer.reload
        expect(synthesizer.voices).to be 1
      end
    end
  end

  describe 'With an identity access token' do
    let(:token) { identity_token(sub: 'sub-creator', username: 'Ada', permissions: ['synthesizers:write']) }
    let(:guest_token) { identity_token(sub: 'sub-guest', username: 'Bob', permissions: ['synthesizers:write']) }
    let!(:creator) { Modusynth::Services::Accounts.instance.from_identity(sub: 'sub-creator', username: 'Ada') }
    let!(:guest) { Modusynth::Services::Accounts.instance.from_identity(sub: 'sub-guest', username: 'Bob') }
    let!(:identity_synthesizer) do
      Modusynth::Services::Synthesizers.instance.create(account: creator, name: 'identity synth')
    end
    let!(:creator_membership) { identity_synthesizer.creator }
    let!(:guest_membership) do
      Modusynth::Models::Social::Membership.create!(
        account: guest, synthesizer: identity_synthesizer, enum_type: 'write'
      )
    end

    describe 'When the creator updates the synthesizer' do
      before do
        put "/#{identity_synthesizer.id}", { name: 'new name', x: 100, y: 200, scale: 2 }, bearer(token)
      end
      it 'Returns a 200 (OK) status code' do
        expect(last_response.status).to be 200
      end
      it 'Returns the correct body' do
        expect(last_response.body).to include_json(name: 'new name', x: 100, y: 200, scale: 2.0)
      end
      it 'Has updated the name' do
        expect(identity_synthesizer.reload.name).to eq 'new name'
      end
      it 'Has updated the position and scale of the creator' do
        expect(creator_membership.reload).to have_attributes(x: 100, y: 200, scale: 2.0)
      end
      it 'Has not moved the guest' do
        expect(guest_membership.reload).to have_attributes(x: 0, y: 0, scale: 1.0)
      end
    end

    describe 'When a guest updates the synthesizer' do
      before do
        put "/#{identity_synthesizer.id}", { name: 'new name', x: 100, y: 200, scale: 2 }, bearer(guest_token)
      end
      it 'Returns a 200 (OK) status code' do
        expect(last_response.status).to be 200
      end
      it 'Has not updated the name' do
        expect(identity_synthesizer.reload.name).to eq 'identity synth'
      end
      it 'Has updated the position and scale of the guest' do
        expect(guest_membership.reload).to have_attributes(x: 100, y: 200, scale: 2.0)
      end
      it 'Has not moved the creator' do
        expect(creator_membership.reload).to have_attributes(x: 0, y: 0, scale: 1.0)
      end
    end

    describe 'When the guest sends the auth_token and the session of the creator' do
      let!(:creator_session) { create(:session, account: creator) }

      before do
        payload = { name: 'new name', x: 100, auth_token: creator_session.token, session: creator_session.id.to_s }
        put "/#{identity_synthesizer.id}", payload, bearer(guest_token)
      end
      it 'Returns a 200 (OK) status code' do
        expect(last_response.status).to be 200
      end
      it 'Has not updated the name' do
        expect(identity_synthesizer.reload.name).to eq 'identity synth'
      end
      it 'Has moved the guest, and not the creator' do
        expect(guest_membership.reload.x).to be 100
        expect(creator_membership.reload.x).to be 0
      end
    end
  end

  include_examples 'authentication', 'put', '/id'
  include_examples 'scopes', 'put', '/id'
end
