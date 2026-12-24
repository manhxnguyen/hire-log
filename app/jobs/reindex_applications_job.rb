# Updates the search after a company was renamed or deleted: its name is part of the words of its
# applications.
class ReindexApplicationsJob < ApplicationJob
  def perform(ids)
    Application.where(id: ids).reindex
  end
end
