# spec/components/crud/table_component_inline_switch_spec.rb
require 'rails_helper'

describe Crud::TableComponent, type: :component do
  let(:tenant) { create(:tenant, is_active: true) }

  describe 'helper methods' do
    it '#inline_editable_column? returns true for inline editable boolean columns' do
      column_config = [
        Crud::ResourceConfig.new(model_class: Tenant) do |c|
          c.column :is_active, label: 'Active', boolean: true, inline_editable: true
        end.columns_config.first
      ]

      component = described_class.new(
        records: [ tenant ],
        columns: [ :is_active ],
        columns_config: column_config
      )

      expect(component.inline_editable_column?(:is_active)).to eq(true)
    end

    it '#inline_editable_column? returns false for non-inline-editable boolean columns' do
      column_config = [
        Crud::ResourceConfig.new(model_class: Tenant) do |c|
          c.column :is_locked, label: 'Locked', boolean: true, inline_editable: false
        end.columns_config.first
      ]

      component = described_class.new(
        records: [ tenant ],
        columns: [ :is_locked ],
        columns_config: column_config
      )

      expect(component.inline_editable_column?(:is_locked)).to eq(false)
    end

    it '#inline_editable_column? returns false for non-boolean columns' do
      column_config = [
        Crud::ResourceConfig.new(model_class: Tenant) do |c|
          c.column :name, label: 'Name', boolean: false
        end.columns_config.first
      ]

      component = described_class.new(
        records: [ tenant ],
        columns: [ :name ],
        columns_config: column_config
      )

      expect(component.inline_editable_column?(:name)).to eq(false)
    end

    it '#can_update_record? returns result of can_update_proc' do
      can_update = ->(record) { record.id.even? }
      component = described_class.new(
        records: [ tenant ],
        columns: [],
        can_update_proc: can_update
      )

      expect(component.can_update_record?(tenant)).to eq(tenant.id.even?)
    end

    it '#get_patch_path returns result of patch_path callable' do
      patch_path = ->(record) { "/path/to/#{record.id}" }
      component = described_class.new(
        records: [ tenant ],
        columns: [],
        patch_path: patch_path
      )

      expect(component.get_patch_path(tenant)).to eq("/path/to/#{tenant.id}")
    end

    it '#get_patch_path returns nil when patch_path is not provided' do
      component = described_class.new(
        records: [ tenant ],
        columns: []
      )

      expect(component.get_patch_path(tenant)).to eq(nil)
    end

    it '#can_update_record? returns true when can_update_proc is not provided' do
      component = described_class.new(
        records: [ tenant ],
        columns: []
      )

      expect(component.can_update_record?(tenant)).to eq(true)
    end
  end
end
