# spec/models/crud/resource_config_spec.rb
require 'rails_helper'

describe Crud::ResourceConfig do
  describe '#column with inline_editable' do
    it 'creates column config with inline_editable defaulted to true for booleans' do
      resource_config = Crud::ResourceConfig.new(model_class: Tenant) do |c|
        c.column :is_active, boolean: true
      end

      column_config = resource_config.columns_config.first
      expect(column_config.inline_editable).to eq(true)
    end

    it 'allows disabling inline_editable for boolean columns' do
      resource_config = Crud::ResourceConfig.new(model_class: Tenant) do |c|
        c.column :is_locked, boolean: true, inline_editable: false
      end

      column_config = resource_config.columns_config.first
      expect(column_config.inline_editable).to eq(false)
    end

    it 'defaults to false for non-boolean columns' do
      resource_config = Crud::ResourceConfig.new(model_class: Tenant) do |c|
        c.column :name, label: 'Name', boolean: false
      end

      column_config = resource_config.columns_config.first
      expect(column_config.inline_editable).to eq(false)
    end

    it 'allows explicitly enabling inline_editable for non-boolean columns' do
      resource_config = Crud::ResourceConfig.new(model_class: Tenant) do |c|
        c.column :status, label: 'Status', boolean: false, inline_editable: true
      end

      column_config = resource_config.columns_config.first
      expect(column_config.inline_editable).to eq(true)
    end
  end
end
