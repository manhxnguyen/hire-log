module JobExtraction
  # Lets Claude fill in what is still open about a job. Returns what is known afterwards (a JobData,
  # or nil) and the problem the user should know about, if any (TracksExtraction::EXTRACTION_ERRORS).
  # Raises Llm::TemporaryError when it is worth trying again later.
  class AskClaude
    Result = Data.define(:data, :problem)

    def self.call(...) = new(...).call

    # `data`: the JobData known so far, or nil. It is never changed, only completed.
    def initialize(application, text:, data:)
      @application = application
      @text = text
      @data = data
    end

    def call
      return Result.new(@data, nil) if @text.blank? || (@data && !@data.gaps?)

      answer = Llm::JobExtractor.call(application: @application, text: @text, known: @data)
      Result.new(@data ? @data.fill_gaps(answer) : answer, ('suspicious' if Llm::InjectionDetector.call(@text)))
    rescue Llm::TemporaryError => error
      raise unless @data&.complete? # otherwise good enough without Claude

      Result.new(@data, error.reason)
    rescue Llm::Error => error
      Result.new(@data, error.reason)
    end
  end
end
