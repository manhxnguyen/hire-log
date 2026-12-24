# Sidebar entries. Each milestone adds its own item when its page exists.
module NavigationHelper
  NavItem = Data.define(:label, :icon, :path)

  def nav_items
    [
      NavItem.new(label: t('navigation.dashboard'), icon: 'fa-gauge-high', path: root_path),
      NavItem.new(label: t('navigation.applications'), icon: 'fa-briefcase', path: applications_path),
      NavItem.new(label: t('navigation.kanban'), icon: 'fa-table-columns', path: kanban_path),
      NavItem.new(label: t('navigation.companies'), icon: 'fa-building', path: companies_path),
      NavItem.new(label: t('navigation.contacts'), icon: 'fa-address-book', path: contacts_path),
      NavItem.new(label: t('navigation.settings'), icon: 'fa-gear', path: settings_path)
    ]
  end

  # Active on the item's page and everything below it (/companies/1/edit → Companies).
  def nav_link_classes(path)
    active = path == root_path ? current_page?(path) : request.path == path || request.path.start_with?("#{path}/")
    'menu-active' if active
  end
end
