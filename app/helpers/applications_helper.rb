module ApplicationsHelper
  STATUS_BADGES = {
    'wishlist' => 'badge-ghost', 'applied' => 'badge-info', 'screening' => 'badge-primary',
    'interviewing' => 'badge-secondary', 'offer' => 'badge-warning', 'accepted' => 'badge-success',
    'rejected' => 'badge-error', 'withdrawn' => 'badge-neutral', 'ghosted' => 'badge-neutral'
  }.freeze

  def status_badge(status)
    tag.span(enum_label(Application, :status, status), class: [ 'badge whitespace-nowrap', STATUS_BADGES.fetch(status) ])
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
