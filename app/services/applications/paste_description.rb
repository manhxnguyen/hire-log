module Applications
  # Saves a job description the user copied from the job page, and has the other fields read from
  # it (spec §3.2 step 6). Returns false, with errors on the application, when nothing was saved.
  class PasteDescription
    def self.call(application, text) = new(application, text).call

    def initialize(application, text)
      @application = application
      @text = clean(text)
    end

    def call
      return JobExtractionJob.perform_later(@application) && true if @application.with_lock { save }

      # Show the text again, so the user does not have to copy it a second time.
      @application.description = @text
      false
    end

    private

    def save
      return error(:blank) if @text.blank?
      return error(:being_read) if @application.extraction_in_progress? && !@application.extraction_retryable?

      @application.assign_attributes(description: @text, description_pasted: true, extraction_status: 'pending', extraction_error: nil)
      @application.user_edited_fields |= %w[description] # the user's own text is never replaced
      @application.save
    end

    def error(type)
      @application.errors.add(:description, type)
      false
    end

    # Plain text: no invisible characters, and no deep indentation, which Markdown shows as code.
    def clean(text)
      return unless text.is_a?(String)

      text.scrub.gsub(/\r\n?/, "\n").gsub(/[\t\u00A0]/, ' ').gsub(HtmlToText::INVISIBLE, '').gsub(/^ {4,}/, '  ').strip
    end
  end
end
