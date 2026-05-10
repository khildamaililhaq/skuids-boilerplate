require 'rails_helper'

RSpec.describe Notification, type: :model do
  it 'has a valid factory' do
    expect(build(:notification)).to be_valid
  end

  it { should belong_to(:user) }
  it { should validate_presence_of(:message) }

  describe '#read!' do
    it 'marks a notification as read' do
      notification = create(:notification, :unread)
      expect { notification.read! }.to change { notification.read? }.from(false).to(true)
    end
  end

  describe '#read?' do
    it 'returns false when unread' do
      notification = build(:notification, :unread)
      expect(notification.read?).to be false
    end

    it 'returns true when read' do
      notification = build(:notification, :read)
      expect(notification.read?).to be true
    end
  end
end
