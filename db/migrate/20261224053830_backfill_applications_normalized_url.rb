# Applications added by hand before URL import existed have no normalized_url. When a user already
# saved the same job twice, only the oldest one gets it (the index is unique per user).
class BackfillApplicationsNormalizedUrl < ActiveRecord::Migration[8.1]
  class Application < ActiveRecord::Base; end

  def up
    Application.where(normalized_url: nil).where.not(source_url: nil).find_each do |application|
      normalized_url = UrlNormalizer.call(application.source_url)
      next if normalized_url.nil? || Application.exists?(user_id: application.user_id, normalized_url:)

      application.update_columns(normalized_url:)
    end
  end

  def down; end
end
