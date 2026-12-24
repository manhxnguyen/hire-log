module Applications
  # The filters and sort order of the applications list, read from URL params (spec §3.3).
  # Shared by the table, the Kanban board and, later, exports.
  #
  # Every param is checked against an allowlist: unknown or malformed values fall back to the
  # default instead of raising, and nothing from the URL ever becomes SQL text.
  class Filter
    include ActiveModel::Model
    include ActiveModel::Attributes

    PERMITTED = [ :q, :company_id, :employment_type, :location_type, :source, :extraction, :date_basis,
                  :range, :from, :to, :sort, :direction, { status: [] } ].freeze
    ENUM_FILTERS = { employment_type: :employment_types, location_type: :location_types, source: :sources }.freeze
    DATE_BASES = %w[applied activity].freeze
    RANGE_DAYS = { '7d' => 7, '30d' => 30, '90d' => 90 }.freeze
    RANGES = [ *RANGE_DAYS.keys, 'all', 'custom' ].freeze
    SORTS = { 'title' => 'asc', 'company' => 'asc', 'status' => 'asc', 'applied_at' => 'desc', 'last_activity_at' => 'desc',
              'relevance' => 'desc' }.freeze
    DIRECTIONS = %w[asc desc].freeze
    DEFAULTS = { date_basis: 'applied', range: '30d', sort: 'last_activity_at' }.freeze
    # A search looks at everything, best match first, unless asked otherwise.
    SEARCH_DEFAULTS = { **DEFAULTS, range: 'all', sort: 'relevance' }.freeze
    DATE_FORMAT = /\A\d{4}-\d{2}-\d{2}\z/

    attribute :q, :string
    attribute :status, default: -> { [] }
    attribute :company_id, :string
    attribute :employment_type, :string
    attribute :location_type, :string
    attribute :source, :string
    attribute :extraction, :string
    attribute :date_basis, :string
    attribute :range, :string
    attribute :from, :string
    attribute :to, :string
    attribute :sort, :string
    attribute :direction, :string

    def self.from_params(user, params) = new(user, params.permit(*PERMITTED))

    def initialize(user, attributes = {})
      @user = user
      super(attributes)
      drop_unknown_values
    end

    def results
      sort == 'relevance' ? found : sorted(matching)
    end

    # The same applications, in no particular order.
    def matching = q ? found.reorder(nil) : filtered(@user.applications)

    # Excerpts with the words searched for; see Search::Applications.excerpts.
    def excerpts(applications)
      q ? Search::Applications.excerpts(user: @user, query: q, applications:) : {}
    end

    # Is there anything to find with the "needs manual import" filter?
    def needs_import?
      extraction.present? || @user.applications.extraction_needs_review.exists?
    end

    # [name, id] pairs for the company select.
    def companies
      @companies ||= @user.companies.alphabetical.pluck(:name, :id)
    end

    # URL params for this filter, without the defaults. `overrides` replace values.
    def to_params(**overrides)
      values = attributes.symbolize_keys.merge(overrides)
      values.delete(:direction) if values[:direction] == SORTS[values[:sort]]
      values.reject { |name, value| value.blank? || value == defaults[name] }
    end

    # Is anything filtered beyond the default list? The sort order does not count.
    def active?
      to_params.except(:sort, :direction).any?
    end

    def custom_range? = range == 'custom'

    private

    def defaults = q ? SEARCH_DEFAULTS : DEFAULTS

    def found = Search::Applications.call(user: @user, query: q, scope: filtered(@user.applications))

    def drop_unknown_values
      self.q = Search::Applications.clean(q).presence
      self.status = Array(status) & Application.statuses.keys
      ENUM_FILTERS.each { |name, values| keep(name, Application.public_send(values).keys) }
      keep(:extraction, Application.extraction_statuses.keys)
      keep(:company_id, companies.map { |_, id| id.to_s }) if company_id.present?
      keep(:date_basis, DATE_BASES)
      keep(:range, RANGES)
      keep(:sort, q ? SORTS.keys : SORTS.keys - %w[relevance])
      keep(:direction, DIRECTIONS, default: SORTS[sort])
      self.from, self.to = custom_range? ? [ iso_date(from), iso_date(to) ] : nil
    end

    def keep(name, allowed, default: defaults[name])
      public_send("#{name}=", public_send(name).presence_in(allowed) || default)
    end

    def iso_date(value)
      Date.iso8601(value).iso8601 if value.to_s.match?(DATE_FORMAT)
    rescue Date::Error
      nil
    end

    def filtered(scope)
      equal = { status: status.presence, company_id: company_id, extraction_status: extraction,
                **ENUM_FILTERS.keys.index_with { public_send(it) } }.compact_blank
      in_date_range(scope.where(equal))
    end

    def in_date_range(scope)
      first, last = dates
      return scope if first.nil? && last.nil?

      days = first..last
      # Whole days in the user's time zone, whatever zone the database uses.
      times = first&.beginning_of_day...last&.next_day&.beginning_of_day
      return scope.where(last_activity_at: times) if date_basis == 'activity'

      # Without an applied date, the day the application was added counts (spec §3.3).
      scope.where(applied_at: days).or(scope.where(applied_at: nil, created_at: times))
    end

    # First and last day, both inclusive; nil means open-ended.
    def dates
      return [ Date.current - RANGE_DAYS[range], nil ] if RANGE_DAYS.key?(range)

      first, last = [ from, to ].map { it.presence&.to_date }
      first && last && first > last ? [ last, first ] : [ first, last ]
    end

    def sorted(scope)
      table = Application.arel_table
      ordered =
        case sort
        when 'status' then scope.in_order_of(:status, direction == 'asc' ? Application.statuses.keys : Application.statuses.keys.reverse)
        when 'company' then scope.left_joins(:company).order(directed(Company.arel_table[:normalized_name]))
        when 'title' then scope.order(directed(table[:title].lower))
        else scope.order(directed(table[sort]))
        end
      ordered.order(table[:id].desc)
    end

    def directed(column)
      (direction == 'asc' ? column.asc : column.desc).nulls_last
    end
  end
end
