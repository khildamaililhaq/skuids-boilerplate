require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'validations' do
    subject { create(:user) }
    it { should validate_presence_of(:email) }
    it 'validates case-insensitive uniqueness of email' do
      create(:user, email: 'TEST@example.com')
      user = build(:user, email: 'test@example.com')
      expect(user).not_to be_valid
      expect(user.errors[:email]).to include('has already been taken')
    end
    it { should validate_presence_of(:username) }
    it { should validate_uniqueness_of(:username).case_insensitive }
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:phone_number) }
    it { should validate_uniqueness_of(:phone_number).case_insensitive }
  end

  describe 'jwt generation' do
    let(:sales_user) { create(:sales_delivery) }
    let(:tenant_user) { create(:tenant_user) }

    it 'generates jti for api user' do
      expect(sales_user.jti).not_to be_nil
    end
  end

  describe '#generate_refresh_token!' do
    let(:sales_user) { create(:sales_delivery) }

    it 'generates a refresh token' do
      sales_user.generate_refresh_token!
      expect(sales_user.refresh_token).to be_present
      expect(sales_user.refresh_token_expires_at).to be_present
    end

    it 'returns the refresh token' do
      token = sales_user.generate_refresh_token!
      expect(token).to eq(sales_user.refresh_token)
    end
  end

  describe '#valid_refresh_token?' do
    let(:sales_user) { create(:sales_delivery) }

    before { sales_user.generate_refresh_token! }

    it 'returns true for valid token' do
      expect(sales_user.valid_refresh_token?(sales_user.refresh_token)).to be true
    end

    it 'returns false for invalid token' do
      expect(sales_user.valid_refresh_token?('invalid')).to be false
    end

    it 'returns false if expired' do
      sales_user.update(refresh_token_expires_at: 1.day.ago)
      expect(sales_user.valid_refresh_token?(sales_user.refresh_token)).to be false
    end
  end

  describe '#revoke_refresh_token!' do
    let(:sales_user) { create(:sales_delivery) }

    before { sales_user.generate_refresh_token! }

    it 'clears the refresh token' do
      sales_user.revoke_refresh_token!
      expect(sales_user.refresh_token).to be_nil
      expect(sales_user.refresh_token_expires_at).to be_nil
    end
  end
end
