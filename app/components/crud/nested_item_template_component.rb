class Crud::NestedItemTemplateComponent < ViewComponent::Base
  extend Dry::Initializer

  option :form
  option :association_name
  option :config

  def render?
    true
  end

  def resolve_route(col_config)
    route = col_config[:route]
    route.is_a?(Proc) ? route.call : route
  end
end
