module Applications
  # Saves a pasted job URL as a new application and queues reading its details (spec §3.2).
  # When the user already has that job, nothing is created and the existing one is returned (A3).
  class CreateFromUrl
    Result = Data.define(:outcome, :application) # outcome: :created, :duplicate or :invalid

    def self.call(...) = new(...).call

    def initialize(user:, url:)
      @user = user
      @url = SafeUrlValidator.with_default_scheme(url)
    end

    def call
      normalized_url = UrlNormalizer.call(@url)
      return Result.new(:invalid, nil) unless normalized_url

      create(normalized_url)
    end

    private

    def create(normalized_url)
      existing = @user.applications.find_by(normalized_url:)
      return Result.new(:duplicate, existing) if existing

      application = @user.applications.create!(source_url: @url, extraction_status: 'pending')
      JobExtractionJob.perform_later(application)
      Result.new(:created, application)
    rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
      # The same URL was submitted twice at the same moment.
      Result.new(:duplicate, @user.applications.find_by!(normalized_url:))
    end
  end
end
