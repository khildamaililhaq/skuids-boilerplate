require 'rails_helper'

RSpec.describe CoreUser, type: :model do
  it { should validate_presence_of(:email) }
  it { should respond_to(:has_role?) }
  it { should respond_to(:add_role) }
  it { should respond_to(:roles) }
end
