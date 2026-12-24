module Search
  # Searches one user's applications (spec §3.5). The rest of the app only knows this class, so
  # another search engine can replace the backend.
  class Applications
    QUERY_MAX_LENGTH = 100

    class << self
      def backend = PgBackend

      # A relation with the matching applications of `scope`, best match first. Every word has to
      # be found; the end of a word may be missing.
      def call(user:, query:, scope: Application.all)
        backend.call(scope: scope.where(user:), query: clean(query))
      end

      # An excerpt around the words found in the description or notes, for each application that
      # has one: { id => [[text, found?], …] }.
      def excerpts(user:, query:, applications:)
        backend.excerpts(scope: Application.where(user:, id: applications.map(&:id)), query: clean(query))
      end

      def clean(query)
        return '' unless query.is_a?(String)

        query.scrub('').gsub(/[[:cntrl:]]/, ' ').squish.first(QUERY_MAX_LENGTH)
      end
    end
  end
end
