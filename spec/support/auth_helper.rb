RSpec.shared_context 'authenticated tenant' do
  let(:tenant) { create(:tenant, :hj_own) }
  let(:user) { create(:tenant_user, tenant: tenant) }

  before do
    # Assuming standard session-based auth or Devise helper
    # Adjust based on how actual authentication works in this app
    # If using Devise:
    sign_in user

    # If using session:
    session[:user_id] = user.id
    session[:tenant_id] = tenant.id
  end
end
