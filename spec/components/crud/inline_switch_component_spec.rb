# spec/components/crud/inline_switch_component_spec.rb
require 'rails_helper'

describe Crud::InlineSwitchComponent, type: :component do
  let(:tenant) { create(:tenant) }

  it 'instantiates with correct parameters' do
    component = described_class.new(
      record: tenant,
      attribute_name: :is_active,
      value: true,
      patch_path: "/tenants/#{tenant.id}",
      can_update: true
    )

    expect(component.record).to eq(tenant)
    expect(component.attribute_name).to eq(:is_active)
    expect(component.value).to eq(true)
    expect(component.patch_path).to eq("/tenants/#{tenant.id}")
    expect(component.can_update).to eq(true)
  end

  it 'returns correct switch_id' do
    component = described_class.new(
      record: tenant,
      attribute_name: :is_active,
      value: true,
      patch_path: "/tenants/#{tenant.id}",
      can_update: true
    )

    expected_id = "inline-switch-tenant-#{tenant.id}-is_active"
    expect(component.switch_id).to eq(expected_id)
  end

  it 'returns badge_class bg-success when value is true' do
    component = described_class.new(
      record: tenant,
      attribute_name: :is_active,
      value: true,
      patch_path: "/tenants/#{tenant.id}",
      can_update: true
    )

    expect(component.badge_class).to eq('bg-success')
  end

  it 'returns badge_class bg-secondary when value is false' do
    component = described_class.new(
      record: tenant,
      attribute_name: :is_active,
      value: false,
      patch_path: "/tenants/#{tenant.id}",
      can_update: true
    )

    expect(component.badge_class).to eq('bg-secondary')
  end

  it 'returns display_text Ya when value is true' do
    component = described_class.new(
      record: tenant,
      attribute_name: :is_active,
      value: true,
      patch_path: "/tenants/#{tenant.id}",
      can_update: true
    )

    expect(component.display_text).to eq('Ya')
  end

  it 'returns display_text Tidak when value is false' do
    component = described_class.new(
      record: tenant,
      attribute_name: :is_active,
      value: false,
      patch_path: "/tenants/#{tenant.id}",
      can_update: true
    )

    expect(component.display_text).to eq('Tidak')
  end

  it 'returns icon_class for check when value is true' do
    component = described_class.new(
      record: tenant,
      attribute_name: :is_active,
      value: true,
      patch_path: "/tenants/#{tenant.id}",
      can_update: true
    )

    expect(component.icon_class).to eq('fas fa-check')
  end

  it 'returns icon_class for times when value is false' do
    component = described_class.new(
      record: tenant,
      attribute_name: :is_active,
      value: false,
      patch_path: "/tenants/#{tenant.id}",
      can_update: true
    )

    expect(component.icon_class).to eq('fas fa-times')
  end

  it 'returns disabled? false when can_update is true' do
    component = described_class.new(
      record: tenant,
      attribute_name: :is_active,
      value: true,
      patch_path: "/tenants/#{tenant.id}",
      can_update: true
    )

    expect(component.disabled?).to eq(false)
  end

  it 'returns disabled? true when can_update is false' do
    component = described_class.new(
      record: tenant,
      attribute_name: :is_active,
      value: true,
      patch_path: "/tenants/#{tenant.id}",
      can_update: false
    )

    expect(component.disabled?).to eq(true)
  end
end
