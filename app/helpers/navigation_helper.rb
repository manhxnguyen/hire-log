# Sidebar entries. Each milestone adds its own item when its page exists.
module NavigationHelper
  NavItem = Data.define(:label, :icon, :path)

  def nav_items
    [
      NavItem.new(label: t('navigation.dashboard'), icon: 'fa-gauge-high', path: root_path),
      NavItem.new(label: t('navigation.settings'), icon: 'fa-gear', path: settings_path)
    ]
  end

  def nav_link_classes(path)
    current_page?(path) ? 'menu-active' : nil
  end
end
