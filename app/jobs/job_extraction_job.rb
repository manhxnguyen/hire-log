# Reads a job's details from its URL. For now it only moves the status: fetching pages and
# filling in the fields come with SafeFetcher and the extractors (M3/02–M3/04).
class JobExtractionJob < ApplicationJob
  queue_as :extraction
  limits_concurrency to: 2, key: ->(application) { "user_#{application.user_id}" }

  discard_on ActiveJob::DeserializationError # the application was deleted

  def perform(application)
    return unless application.extraction_in_progress? # already handled by another run

    application.update!(extraction_status: 'processing')
    application.finish_extraction!('needs_review', error: 'unavailable')
  rescue StandardError
    application.finish_extraction!('failed', error: 'unexpected')
    raise
  end
end
