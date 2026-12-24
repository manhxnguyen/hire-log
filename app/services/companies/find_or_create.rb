module Companies
  # Returns the user's company for a job (used by imports in M3): matched by website domain
  # first, then by normalized name ("Acme, Inc." = "ACME"); created when nothing matches.
  # Returns nil when there is no name and no domain match.
  class FindOrCreate
    def self.call(user:, name:, website: nil) = new(user:, name:, website:).call

    def initialize(user:, name:, website: nil)
      @user = user
      @name = name.to_s.squish.first(Company::NAME_MAX_LENGTH)
      @website = SafeUrlValidator.with_default_scheme(website)
    end

    def call
      find_existing || create
    end

    private

    def companies = Company.for_user(@user)

    def find_existing
      (domain && companies.find_by(domain:)) || (@name.present? && companies.find_by(normalized_name: Company.normalize_name(@name)))
    end

    def create
      return if @name.blank?

      # An unsafe website must not block the import: keep the company without it.
      website = @website if SafeUrlValidator.safe?(@website)
      # Savepoint, so losing a race does not abort a transaction opened by the caller.
      company = Company.transaction(requires_new: true) { companies.create(name: @name, website:) }
      company.persisted? ? company : find_existing
    rescue ActiveRecord::RecordNotUnique
      find_existing # another job created it at the same moment
    end

    def domain
      return @domain if defined?(@domain)

      @domain = (Company.domain_from(@website) if SafeUrlValidator.safe?(@website))
    end
  end
end
