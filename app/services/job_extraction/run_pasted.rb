module JobExtraction
  # Reads a job from the description the user pasted, for pages Hirelog can't open (spec §3.2
  # step 6). Raises Llm::TemporaryError when it is worth trying again later.
  class RunPasted
    def self.call(application) = new(application).call

    def initialize(application)
      @application = application
    end

    def call
      result = AskClaude.call(@application, text: @application.description, data: known)
      # There is no page to check here; the user only has to fill in the rest.
      problem = result.problem == 'unavailable' ? 'incomplete' : result.problem
      Fill.call(@application, result.data, problem:)
      Rails.logger.info("Job extraction: application=#{@application.id} adapter=Pasted " \
                        "status=#{@application.extraction_status} reason=#{@application.extraction_error}")
    end

    private

    def known
      company = Company.find_by(id: @application.company_id, user_id: @application.user_id)
      fields = JobData.members - %i[company_name company_website]
      JobData.new(**fields.index_with { @application.public_send(it) }, company_name: company&.name, company_website: nil)
    end
  end
end
