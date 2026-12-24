module ApplicationsHelper
  STATUS_BADGES = {
    'wishlist' => 'badge-ghost', 'applied' => 'badge-info', 'screening' => 'badge-primary',
    'interviewing' => 'badge-secondary', 'offer' => 'badge-warning', 'accepted' => 'badge-success',
    'rejected' => 'badge-error', 'withdrawn' => 'badge-neutral', 'ghosted' => 'badge-neutral'
  }.freeze

  def status_badge(status)
    tag.span(enum_label(Application, :status, status), class: [ 'badge whitespace-nowrap', STATUS_BADGES.fetch(status) ])
  end

  EXTRACTION_BADGES = {
    'pending' => 'badge-ghost', 'processing' => 'badge-info', 'done' => 'badge-success',
    'needs_review' => 'badge-warning', 'failed' => 'badge-error'
  }.freeze

  def extraction_badge(status)
    tag.span(enum_label(Application, :extraction_status, status), class: [ 'badge whitespace-nowrap', EXTRACTION_BADGES.fetch(status) ])
  end

  # The saved title, or "Job at jobs.lever.co" until the title of a pasted URL is known.
  def application_title(application)
    return application.title_in_database if application.title_in_database

    host = URI.parse(application.source_url_in_database).host.delete_prefix('www.') if application.source_url_in_database
    host ? t('applications.untitled_at', host:) : t('applications.untitled')
  end

  # Table header that sorts by a column; clicking the active one reverses it.
  def sort_header(filter, column, label)
    active = filter.sort == column
    direction = Applications::Filter::SORTS[column]
    direction = (Applications::Filter::DIRECTIONS - [ filter.direction ]).first if active
    icon = { 'asc' => 'fa-arrow-up', 'desc' => 'fa-arrow-down' }[filter.direction] if active

    tag.th(scope: 'col', aria: { sort: ({ 'asc' => 'ascending', 'desc' => 'descending' }[filter.direction] if active) }) do
      link_to applications_path(filter.to_params(sort: column, direction:)), class: 'link link-hover whitespace-nowrap' do
        safe_join([ label, (tag.i(class: "fa-solid #{icon} text-xs", aria: { hidden: true }) if icon) ].compact, ' ')
      end
    end
  end

  # "… 5 years of <mark>Rails</mark> …" from Search::Applications.excerpts; nil without an excerpt.
  def search_excerpt(parts)
    return unless parts

    text = parts.map { |part, found| found ? tag.mark(part) : part }
    tag.p(safe_join([ '…', *text, '…' ]), class: 'max-w-prose text-sm font-normal break-words text-base-content/70')
  end

  # [label, value] pairs for one of the filter's own selects (:range, :date_basis).
  def filter_options(attribute, values)
    values.map { [ enum_label(Applications::Filter, attribute, it), it ] }
  end

  # "USD 120,000 – 150,000 / year"; nil when there is no salary.
  def salary_text(application)
    amounts = [ application.salary_min, application.salary_max ].compact.uniq
                .map { number_with_precision(it, precision: 2, strip_insignificant_zeros: true, delimiter: ',', separator: '.') }
    return if amounts.empty?

    period = enum_label(Application, :salary_period, application.salary_period)
    [ application.salary_currency, amounts.join(' – '), ("/ #{period}" if period) ].compact.join(' ')
  end
end
