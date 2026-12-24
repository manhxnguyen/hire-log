module InterviewRoundsHelper
  OUTCOME_BADGES = { 'pending' => 'badge-ghost', 'passed' => 'badge-success', 'failed' => 'badge-error' }.freeze

  def outcome_badge(outcome)
    tag.span(enum_label(InterviewRound, :outcome, outcome), class: [ 'badge whitespace-nowrap', OUTCOME_BADGES.fetch(outcome) ])
  end

  # "Round 2 · Pairing session"
  def round_title(round)
    [ t('interview_rounds.number', number: round.position), round.name ].compact.join(' · ')
  end
end
