require 'rails_helper'

RSpec.describe Tenant, type: :model do
  it 'has a valid factory' do
    expect(build(:tenant)).to be_valid
  end

  it { should have_many(:tenant_users).dependent(:destroy) }
  it { should have_many(:areas).dependent(:destroy) }

  describe 'hierarchy helpers' do
    let(:parent) { create(:tenant, :hj_own) }
    let(:child)  { create(:tenant, :licensed, parent_tenant: parent) }

    it 'identifies root tenant' do
      expect(parent.is_root?).to be true
      expect(child.is_root?).to be false
    end
  end
end
