module ExportsHelper
  EXPORTS_SHOWN = 3

  def recent_exports = Current.user.exports.available.newest_first.limit(EXPORTS_SHOWN)
end
