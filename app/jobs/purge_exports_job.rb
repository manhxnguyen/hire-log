# Deletes exports after a day, with their files (config/recurring.yml).
class PurgeExportsJob < ApplicationJob
  def perform
    Export.expired.find_each(&:destroy!)
  end
end
