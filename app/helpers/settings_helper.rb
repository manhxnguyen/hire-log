module SettingsHelper
  # Time zone choices as [label, IANA id], grouped so each id appears once
  # ("(GMT+07:00) Bangkok, Hanoi" → Asia/Bangkok). A detected zone that Rails does not list
  # (e.g. Asia/Ho_Chi_Minh) is added on top so the current value is always selectable.
  def time_zone_options(current)
    groups = ActiveSupport::TimeZone.all.group_by { it.tzinfo.name }
    options = groups.map { |id, zones| [ "(GMT#{zones.first.formatted_offset}) #{zones.map(&:name).join(', ')}", id ] }
    return options if current.blank? || groups.key?(current)

    zone = ActiveSupport::TimeZone[current] if User.canonical_time_zone(current)
    return options unless zone

    [ [ "(GMT#{zone.formatted_offset}) #{current}", current ], *options ]
  end

  def locale_options
    [ [ t('settings.appearance.locale_auto'), '' ] ] +
      I18n.available_locales.map { |locale| [ t("layouts.locale_switcher.#{locale}"), locale.to_s ] }
  end

  def theme_options
    User::THEMES.map { |theme| [ t("layouts.theme_switcher.#{theme}"), theme ] }
  end
end
