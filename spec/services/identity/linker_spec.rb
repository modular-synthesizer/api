# frozen_string_literal: true

RSpec.describe Modusynth::Services::Identity::Linker do
  let(:linker) { described_class.new }
  let(:accounts) { Modusynth::Models::Account }

  def entry(sub, email)
    { 'sub' => sub, 'email' => email }
  end

  it 'links the former account with the same email, case and spaces ignored' do
    former = create(:account, email: 'Ada@Example.com')

    report = linker.link([entry('ada', ' ada@example.com ')])

    expect(report.linked).to eq ['ada']
    expect(former.reload.identity_sub).to eq 'ada'
  end

  it 'is idempotent' do
    create(:account, email: 'ada@example.com')
    linker.link([entry('ada', 'ada@example.com')])

    report = linker.link([entry('ada', 'ada@example.com')])

    expect(report.already_linked).to eq ['ada']
    expect(report.linked).to be_empty
  end

  it 'leaves alone an identity account without a former account' do
    report = linker.link([entry('newcomer', 'new@example.com')])
    expect(report.without_former_account).to eq ['newcomer']
  end

  it 'replaces an empty projection created by a token before the link' do
    former = create(:account, email: 'ada@example.com')
    projection = accounts.create!(identity_sub: 'ada', username: 'Ada')

    report = linker.link([entry('ada', 'ada@example.com')])

    expect(report.removed_projections).to eq ['ada']
    expect(accounts.where(id: projection.id).exists?).to be false
    expect(former.reload.identity_sub).to eq 'ada'
  end

  it 'refuses to drop a projection that already has synthesizers' do
    former = create(:account, email: 'ada@example.com')
    projection = accounts.create!(identity_sub: 'ada', username: 'Ada')
    Modusynth::Services::Synthesizers.instance.create(name: 'new synth', account: projection)

    report = linker.link([entry('ada', 'ada@example.com')])

    expect(report.conflicts).to eq('ada' => 'the projection created by the token already has synthesizers')
    expect(former.reload.identity_sub).to be_nil
  end

  it 'reports several former accounts with the same email' do
    create(:account, email: 'ada@example.com')
    create(:account, email: 'ADA@example.com')

    expect(linker.link([entry('ada', 'ada@example.com')]).conflicts.keys).to eq ['ada']
  end

  it 'reports a former account linked to another sub' do
    create(:account, email: 'ada@example.com', identity_sub: 'someone-else')
    expect(linker.link([entry('ada', 'ada@example.com')]).conflicts.keys).to eq ['ada']
  end

  it 'writes nothing in a dry run' do
    former = create(:account, email: 'ada@example.com')

    report = linker.link([entry('ada', 'ada@example.com')], dry_run: true)

    expect(report.linked).to eq ['ada']
    expect(former.reload.identity_sub).to be_nil
  end

  it 'gives the former synthesizers to the identity caller once linked' do
    former = create(:account, email: 'ada@example.com')
    Modusynth::Services::Synthesizers.instance.create(name: 'old synth', account: former)
    linker.link([entry('ada', 'ada@example.com')])

    session = Modusynth::Services::Authentication.instance.authenticate(
      {}, "Bearer #{identity_token(sub: 'ada', username: 'Ada')}"
    )

    expect(session.account.id).to eq former.id
    expect(session.account.memberships.count).to be 1
  end
end
