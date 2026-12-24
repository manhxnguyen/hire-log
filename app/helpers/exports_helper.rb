module ExportsHelper
  EXPORTS_SHOWN = 3

  # `scope`: which kind of exports.
  def recent_exports(scope) = Current.user.exports.available.merge(scope).newest_first.limit(EXPORTS_SHOWN)
end
