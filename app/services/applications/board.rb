module Applications
  # The Kanban board (spec §3.3): the filtered applications in one column per status, with the
  # statuses that end an application together in "closed". Newest activity first.
  class Board
    CLOSED = %w[rejected withdrawn ghosted].freeze
    COLUMNS = { **(Application.statuses.keys - CLOSED).index_with { [ it ] }, 'closed' => CLOSED }.freeze
    PAGE_SIZE = 50
    CARD_FIELDS = %i[id user_id title source_url company_id status location_type extraction_status last_activity_at].freeze

    # `counts`: applications per status, for all pages. `next_page`: nil on the last page.
    Column = Data.define(:key, :counts, :applications, :next_page) do
      def count = counts.values.sum
    end

    # `closed`: whether the "closed" column is open and needs its cards.
    def initialize(filter, closed: false)
      @filter = filter
      @closed = closed
    end

    def closed_open? = @closed

    def empty? = counts.empty?

    # Every column with its first page: one query for the counts and one for the cards.
    def columns
      COLUMNS.map do |key, statuses|
        in_column = counts.slice(*statuses)
        cards = first_cards.select { it.status.in?(statuses) }.first(PAGE_SIZE)
        Column.new(key:, counts: in_column, applications: cards, next_page: (2 if cards.any? && in_column.values.sum > PAGE_SIZE))
      end
    end

    # The cards of a later page of one column.
    def column(key, page:)
      cards = cards(COLUMNS.fetch(key)).offset((page - 1) * PAGE_SIZE).limit(PAGE_SIZE + 1).to_a
      Column.new(key:, counts: {}, applications: cards.first(PAGE_SIZE), next_page: (page + 1 if cards.size > PAGE_SIZE))
    end

    private

    def counts
      @counts ||= @filter.matching.group(:status).count
    end

    def cards(statuses)
      @filter.matching.where(status: statuses).recent_activity.select(*CARD_FIELDS).preload(:company)
    end

    def first_cards
      @first_cards ||= begin
        statuses = COLUMNS.except(*('closed' unless @closed)).values.flatten
        ranked = @filter.matching.select(:id, 'ROW_NUMBER() OVER (PARTITION BY status ORDER BY last_activity_at DESC, id DESC) AS position')
        first = Application.unscoped.from(ranked, :ranked).where('ranked.position <= ?', PAGE_SIZE).select('ranked.id')
        cards(statuses).where(id: first).to_a
      end
    end
  end
end
