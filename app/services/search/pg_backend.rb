module Search
  # PostgreSQL full-text search with pg_search; see Searchable for what is searched.
  class PgBackend
    MARKS = /#{Searchable::MARK_START}(.*?)#{Searchable::MARK_STOP}/m
    MARKDOWN = /[*_`#>|]+/

    # The searched text has spaces in place of these characters too.
    def self.call(scope:, query:) = scope.full_text(query.tr(Searchable::SEPARATORS, ' '))

    def self.excerpts(scope:, query:)
      return {} if query.empty?

      call(scope:, query:).select(:id).with_pg_search_highlight.filter_map do |application|
        text = application.pg_search_highlight.gsub(MARKDOWN, ' ').squish
        next unless text.match?(MARKS)

        # split keeps the captured words: they are every second part.
        [ application.id, text.split(MARKS).each_with_index.map { |part, index| [ part, index.odd? ] } ]
      end.to_h
    end
  end
end
