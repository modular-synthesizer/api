describe Modusynth::Controllers::Modules do
  def app
    Modusynth::Controllers::Modules
  end

  let!(:account) { create(:random_admin) }
  let!(:session) { create(:session, account: account) }
  let!(:synth) { Modusynth::Services::Synthesizers.instance.create(account:, name: 'test synth') }

  describe 'POST /' do
    let!(:blueprint) { create(:VCA) }

    describe 'Nominal case' do
      before do
        payload = {
          synthesizer_id: synth.id.to_s,
          blueprint_id: blueprint.id.to_s,
          auth_token: session.token
        }
        post '/', payload.to_json
      end

      it 'Returns a 201 (Created) status code' do
        expect(last_response.status).to be 201
      end
      it 'Returns the correct body' do
        expect(last_response.body).to include_json({
                                                     id: have_attributes(size: 24),
                                                     category: 'blueprints',
                                                     type: 'VCA',
                                                     nodes: [
                                                       { name: 'gain', generator: 'GainNode' }
                                                     ],
                                                     links: [],
                                                     voices: 1,
                                                     parameters: [
                                                       {
                                                         name: 'gainparam',
                                                         field: 'gain',
                                                         value: 50,
                                                         targets: ['gain'],
                                                         minimum: 0,
                                                         maximum: 100,
                                                         step: 1,
                                                         precision: 0,
                                                         default: 50,
                                                       }
                                                     ],
                                                     ports: [
                                                       { name: 'INPUT', target: 'gain', index: 0 },
                                                       { name: 'OUTPUT', target: 'gain', index: 0 }
                                                     ]
                                                   })
      end

      describe 'The created module' do
        let(:creation) { Modusynth::Models::Module.first }
        it 'Has the correct synthesizer' do
          expect(creation.synthesizer_id.to_s).to eq synth.id.to_s
        end
        it 'Has the correct blueprint' do
          expect(creation.blueprint_id.to_s).to eq blueprint.id.to_s
        end
        it 'Has parameters corresponding to the number of parameters' do
          expect(creation.parameters.size).to be 1
        end
        it 'Has the correct name for the gain parameter value' do
          expect(creation.parameters.first.name).to eq 'gainparam'
        end
        it 'Has the correct value for the gain parameter value' do
          expect(creation.parameters.first.value).to eq 50.0
        end
      end
    end
    describe 'Place of the created module' do
      # The VCA is 3 slots wide.
      def add_module(slot:, slots: 10, rack: 0, synthesizer: synth)
        create(:module, synthesizer:, blueprint: create(:blueprint, slots:), slot:, rack:)
      end

      def create_module(**place)
        payload = { synthesizer_id: synth.id.to_s, blueprint_id: blueprint.id.to_s, auth_token: session.token }
        post '/', payload.merge(place).to_json
      end

      it 'Is the first slot of an empty synthesizer' do
        create_module
        expect(last_response.body).to include_json(rack: 0, slot: 0)
      end
      it 'Is right after the last module if there is no gap, whatever their order of creation' do
        add_module(slot: 10)
        add_module(slot: 0)
        create_module
        expect(last_response.body).to include_json(rack: 0, slot: 20)
      end
      it 'Is the first gap large enough, skipping a narrower one' do
        add_module(slot: 0)
        add_module(slot: 12)
        add_module(slot: 25)
        create_module
        expect(last_response.body).to include_json(rack: 0, slot: 22)
      end
      it 'Ignores the modules of another rack' do
        add_module(slot: 0, rack: 1)
        create_module
        expect(last_response.body).to include_json(rack: 0, slot: 0)
      end
      it 'Ignores the modules of another synthesizer' do
        add_module(slot: 0, synthesizer: create(:synthesizer))
        create_module
        expect(last_response.body).to include_json(rack: 0, slot: 0)
      end
      it 'Is the requested place if the slot and the rack are given, even if it is taken' do
        add_module(slot: 0, rack: 2)
        create_module(slot: 4, rack: 2)
        expect(last_response.body).to include_json(rack: 2, slot: 4)
      end
      it 'Is the first slot of the requested rack if only the rack is given' do
        add_module(slot: 0)
        create_module(rack: 1)
        expect(last_response.body).to include_json(rack: 1, slot: 0)
      end
      it 'Is the requested slot of the first rack if only the slot is given' do
        add_module(slot: 0)
        create_module(slot: 4)
        expect(last_response.body).to include_json(rack: 0, slot: 4)
      end
    end
    describe 'Alternative case' do
      describe 'The module is created by another user with the write permission' do
        let!(:guest) { create(:random_admin) }
        let!(:guest_session) { create(:session, account: guest) }
        let!(:membership) { create(:membership, account: guest, synthesizer: synth, enum_type: 'write') }

        before do
          payload = {
            synthesizer_id: synth.id.to_s,
            blueprint_id: blueprint.id.to_s,
            auth_token: guest_session.token
          }
          post '/', payload.to_json
        end

        it 'Returns a 201 (Created) status code' do
          expect(last_response.status).to be 201
        end
      end
    end
    describe 'Error case' do
      describe 'The module is created by another user with the read permission' do
        let!(:guest) { create(:random_admin) }
        let!(:guest_session) { create(:session, account: guest) }
        let!(:membership) { create(:membership, account: guest, synthesizer: synth, enum_type: 'read') }

        before do
          payload = {
            synthesizer_id: synth.id.to_s,
            blueprint_id: blueprint.id.to_s,
            auth_token: guest_session.token
          }
          post '/', payload.to_json
        end

        it 'Returns a 403 (Forbidden) status code' do
          expect(last_response.status).to be 403
        end
        it 'Returns the correct body' do
          expect(last_response.body).to include_json(key: 'authorization', message: 'forbidden')
        end
        it 'Has not created a module' do
          expect(Modusynth::Models::Module.count).to be 0
        end
      end
      describe 'The module is created by a user without a membership in the synthesizer' do
        let!(:stranger) { create(:random_admin) }
        let!(:stranger_session) { create(:session, account: stranger) }

        before do
          payload = {
            synthesizer_id: synth.id.to_s,
            blueprint_id: blueprint.id.to_s,
            auth_token: stranger_session.token
          }
          post '/', payload.to_json
        end

        it 'Returns a 403 (Forbidden) status code' do
          expect(last_response.status).to be 403
        end
        it 'Returns the correct body' do
          expect(last_response.body).to include_json(key: 'authorization', message: 'forbidden')
        end
        it 'Has not created a module' do
          expect(Modusynth::Models::Module.count).to be 0
        end
      end
      describe 'The synthesizer does not exist' do
        before { post '/', { synthesizer_id: 'unknown', auth_token: session.token }.to_json }

        it 'Returns a 404 (Not Found) status code' do
          expect(last_response.status).to be 404
        end
        it 'Returns the correct body' do
          expect(last_response.body).to include_json(
            key: 'synthesizer_id', message: 'unknown'
          )
        end
      end
    end
  end

  include_examples 'authentication', 'post', '/'
  include_examples 'scopes', 'post', '/'
end
