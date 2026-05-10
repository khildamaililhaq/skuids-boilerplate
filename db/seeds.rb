# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end
#
# Seed a core user
core_user = CoreUser.find_by(email: 'admin@core.local')

if core_user.nil?
  core_user = CoreUser.create!(
    email: 'admin@core.local',
    name: 'Admin Core',
    username: 'admin_core',
    phone_number: '0867162311',
    address: 'Jl. Admin Core No.1',
    password: 'password123',
    password_confirmation: 'password123'
  )
end

# Assign SuperAdmin role
core_user.assign_role("SuperAdmin") unless core_user.current_role == "SuperAdmin"

puts "✓ CoreUser created with SuperAdmin role"

# Seed Menu Permissions - Default: All menus visible for all roles with parent-child hierarchy
puts "Seeding menu permissions via rake task..."
Rake::Task['db:seed:menu'].invoke
