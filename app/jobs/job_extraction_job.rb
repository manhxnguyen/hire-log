# Reads a job's details from its URL, or from the description the user pasted.
class JobExtractionJob < ApplicationJob
  queue_as :extraction
  limits_concurrency to: 2, key: ->(application) { "user_#{application.user_id}" }

  discard_on ActiveJob::DeserializationError # the application was deleted
  retry_on SafeFetcher::TemporaryError, Llm::TemporaryError, attempts: 3, wait: :polynomially_longer do |job, error|
    job.arguments.first.finish_extraction!('failed', error: error.reason)
  end

  def perform(application)
    return unless application.extraction_in_progress? # already handled by another run

    application.update!(extraction_status: 'processing')
    (application.pasted_text? ? JobExtraction::RunPasted : JobExtraction::Run).call(application)
  rescue SafeFetcher::TemporaryError, Llm::TemporaryError
    raise # retried above; the application stays "processing" meanwhile
  rescue StandardError
    application.finish_extraction!('failed', error: 'unexpected')
    raise
  end
end
