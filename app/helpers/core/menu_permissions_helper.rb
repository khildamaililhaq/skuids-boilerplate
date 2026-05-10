module Core::MenuPermissionsHelper
  def menu_permission_rows(menu_structure, parent_key: nil, depth: 0)
    menu_structure.flat_map do |item|
      row = {
        key: item[:key],
        label: item[:label],
        depth: depth,
        parent_key: parent_key,
        is_parent: item[:is_parent]
      }

      children = item[:children].present? ?
        menu_permission_rows(item[:children], parent_key: item[:key], depth: depth + 1) :
        []

      [ row ] + children
    end
  end

  def menu_permission_checkbox_tag(context_type:, role:, level:, row:, permissions_hash:)
    field_name = level ? "tenant_permissions[#{level}][#{role}]" : "core_permissions[#{role}]"
    data_attrs = {}

    if row[:is_parent]
      data_attrs[:target_children] = menu_permission_group_id(context_type, level, role, row[:key])
    end

    if row[:parent_key].present?
      data_attrs[:parent_id] = menu_permission_group_id(context_type, level, role, row[:parent_key])
    end

    css_classes = [ "form-check-input", "menu-permissions-input" ]
    css_classes << "parent-checkbox" if row[:is_parent]

    tag.input(
      type: "checkbox",
      name: "#{field_name}[#{row[:key]}][]",
      value: "on",
      class: css_classes.join(" "),
      id: menu_permission_checkbox_id(context_type, level, role, row[:key]),
      checked: menu_permission_checked?(permissions_hash, level, role, row[:key]),
      data: data_attrs.presence,
      aria: { label: "#{row[:label]} - #{role}" }
    )
  end

  def menu_permission_parent_group_id(context_type, level, role, row)
    return nil if row[:parent_key].blank?

    menu_permission_group_id(context_type, level, role, row[:parent_key])
  end

  private

  def menu_permission_checked?(permissions_hash, level, role, menu_key)
    key = level ? "#{level}_#{role}_#{menu_key}" : "#{role}_#{menu_key}"
    permissions_hash[key].present?
  end

  def menu_permission_group_id(context_type, level, role, menu_key)
    [ context_type, level, role, "children", menu_key ].compact.join("_").gsub(" ", "_")
  end

  def menu_permission_checkbox_id(context_type, level, role, menu_key)
    [ context_type, level, role, menu_key ].compact.join("_").gsub(" ", "_")
  end
end
