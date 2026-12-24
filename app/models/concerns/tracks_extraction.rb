# Reading a job's details from its URL (spec §3.2). `extraction_status` is separate from the
# application's own status (spec A5) and stays empty for applications added by hand.
module TracksExtraction
  extend ActiveSupport::Concern

  # Why a job could not be read; the UI has a message for each.
  EXTRACTION_ERRORS = %w[
    unavailable incomplete unexpected blocked needs_javascript not_found unreachable too_large unsupported_type forbidden_address
    no_api_key daily_limit invalid_api_key ai_billing ai_unavailable ai_no_answer ai_failed suspicious
  ].freeze
  STALLED_AFTER = 5.minutes

  included do
    enum :extraction_status, %w[pending processing done needs_review failed].index_by(&:itself),
         prefix: :extraction, validate: { allow_nil: true }
    validates :extraction_error, inclusion: { in: EXTRACTION_ERRORS }, allow_nil: true
  end

  # Whether to read the user's pasted description instead of the job page.
  def pasted_text? = description_pasted? && description.present?

  def extraction_in_progress? = extraction_pending? || extraction_processing?

  # A stopped server loses its running jobs, so "in progress" can't be trusted forever.
  def extraction_retryable?
    return false unless source_url || pasted_text? # nothing to read

    extraction_needs_review? || extraction_failed? || (extraction_in_progress? && updated_at < STALLED_AFTER.ago)
  end

  # Queues another attempt. Returns false when there is nothing to retry (e.g. a double click).
  def retry_extraction
    queued = with_lock { extraction_retryable? && update!(extraction_status: 'pending', extraction_error: nil) }
    JobExtractionJob.perform_later(self) if queued
    queued
  end

  def finish_extraction!(status, error: nil)
    update!(extraction_status: status, extraction_error: error)
  end
end
