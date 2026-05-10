# frozen_string_literal: true

#
# Shared example for policies that permit index? and show? actions.
# Usage:
#   include_examples "a permissive policy", PolicyClass, :record_factory
#   include_examples "a permissive policy", PolicyClass, :record_factory, :core_user
#

RSpec.shared_examples "a permissive policy" do |policy_class, record_factory, user_factory = :tenant_user|
  let(:user)   { create(user_factory) }
  let(:record) { record_factory ? create(record_factory) : nil }

  # The `permit` Pundit matcher expects the subject to be the policy CLASS
  subject { policy_class }

  permissions :index? do
    it { is_expected.to permit(user, record) }
  end

  permissions :show? do
    it { is_expected.to permit(user, record) }
  end
end

# Shared example for fully-permissive policies where ALL CRUD actions return true.
RSpec.shared_examples "a fully permissive policy" do |policy_class, record_factory, user_factory = :tenant_user|
  let(:user)   { create(user_factory) }
  let(:record) { record_factory ? create(record_factory) : nil }

  subject { policy_class }

  permissions :index? do
    it { is_expected.to permit(user, record) }
  end

  permissions :show? do
    it { is_expected.to permit(user, record) }
  end

  permissions :create? do
    it { is_expected.to permit(user, record) }
  end

  permissions :update? do
    it { is_expected.to permit(user, record) }
  end

  permissions :destroy? do
    it { is_expected.to permit(user, record) }
  end
end
