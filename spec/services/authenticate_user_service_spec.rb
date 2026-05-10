require 'rails_helper'

describe AuthenticateUserService do
  let(:password) { 'securepass123' }


  context 'with a CoreUser' do
    let!(:user) do
      FactoryBot.create(:core_user,
        username: 'coreuser',
        password: password,
        password_confirmation: password,
        name: 'Core User',
        address: 'Jl. Core User',
        phone_number: '08123456789',
        email: 'coreuser@example.com'
      )
    end

    it 'authenticates with correct credentials' do
      service = described_class.new(username: 'coreuser', password: password)
      expect(service.call).to eq(user)
    end

    it 'returns nil with wrong password' do
      service = described_class.new(username: 'coreuser', password: 'wrongpass')
      expect(service.call).to be_nil
    end

    it 'returns nil with unknown username' do
      service = described_class.new(username: 'notfound', password: password)
      expect(service.call).to be_nil
    end
  end


  context 'with a TenantUser' do
    let!(:tenant) { FactoryBot.create(:tenant) }
    let!(:user) do
      FactoryBot.create(:tenant_user,
        username: 'tenantuser',
        password: password,
        password_confirmation: password,
        name: 'Tenant User',
        address: 'Jl. Tenant User',
        phone_number: '08123456780',
        email: 'tenantuser@example.com',
        tenant: tenant
      )
    end

    it 'authenticates with correct credentials' do
      service = described_class.new(username: 'tenantuser', password: password)
      expect(service.call).to eq(user)
    end

    it 'returns nil with wrong password' do
      service = described_class.new(username: 'tenantuser', password: 'wrongpass')
      expect(service.call).to be_nil
    end
  end
end
