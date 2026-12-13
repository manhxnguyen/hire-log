module ThemeHelper
  # <html> attributes for a signed-in user's saved theme: rendered by the server so the page
  # never flashes, and read by the inline head script to sync localStorage.
  def user_theme_attributes
    theme = Current.user&.theme
    return {} unless theme

    { data: { user_theme: theme, theme: (theme unless theme == 'system') } }
  end
end
