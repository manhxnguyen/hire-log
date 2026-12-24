module Analytics
  # The numbers of the dashboard (spec §4) for the applications of an Applications::Filter, and
  # the interviews coming up, whatever the filter.
  class Dashboard
    UPCOMING_DAYS = 14
    REACHED_OFFER = %w[offer accepted].freeze
    # Applications change `updated_at` with everything counted here. The expiry is only for two
    # changes saved at the same moment, of which the cache could miss one.
    EXPIRES_IN = 10.minutes

    # `counts`: applications per current status. `offers`: that ever reached an offer.
    # `interviewed`: with an interview round. `succeeded`: with both.
    Numbers = Data.define(:counts, :offers, :interviewed, :succeeded) do
      def total = counts.values.sum

      # Per cent; nil without interviews.
      def success_rate = interviewed.zero? ? nil : (100.0 * succeeded / interviewed).round
    end

    def self.call(...) = new(...)

    def initialize(user:, filter:)
      @user = user
      @filter = filter
    end

    def numbers
      @numbers ||= Numbers.new(**Rails.cache.fetch(cache_key, expires_in: EXPIRES_IN) { count })
    end

    # Rounds without a result in the next two weeks, soonest first. Not for closed applications.
    def upcoming
      @upcoming ||= InterviewRound.outcome_pending_between(Time.current, UPCOMING_DAYS.days.from_now.end_of_day)
                                  .where(application_id: @user.applications.where.not(status: Applications::Board::CLOSED).select(:id))
                                  .preload(:interviewers, application: :company).to_a
    end

    private

    def count
      offered = StatusChange.where(to_status: REACHED_OFFER).select(:application_id)
      interviewed = matching.where(id: InterviewRound.select(:application_id))
      { counts: matching.group(:status).count, offers: matching.where(id: offered).count,
        interviewed: interviewed.count, succeeded: interviewed.where(id: offered).count }
    end

    def matching = @filter.matching

    # "Last 30 days" moves on with the user's day, so the day and zone are part of the key.
    def cache_key
      applications, changed_at = @user.applications.pick(Arel.sql('COUNT(*)'), Arel.sql('MAX(applications.updated_at)'))
      [ 'dashboard', @user.id, applications, changed_at&.iso8601(6), Date.current.iso8601, Time.zone.name, @filter.to_params.to_query ]
    end
  end
end
