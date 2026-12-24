# Interview rounds of an application. They live in a Turbo Frame on the application page: every
# action renders that page or returns to it, so it also works without JavaScript.
class InterviewRoundsController < ApplicationController
  include ApplicationPage

  before_action :set_application
  before_action :set_round, only: %i[edit update destroy]

  def new
    @round = @application.interview_rounds.new(position: InterviewRound.next_position(@application.id))
    render_page
  end

  def create
    @round = @application.interview_rounds.new
    save_round
  end

  def edit
    render_page
  end

  def update
    save_round
  end

  def destroy
    @round.destroy!
    @application.touch(:last_activity_at)
    redirect_to @application, status: :see_other
  end

  private

  def set_application
    @application = Current.user.applications.find(params.expect(:application_id))
  end

  def set_round
    @round = @application.interview_rounds.find(params.expect(:id))
  end

  def save_round
    if InterviewRounds::Save.call(user: Current.user, application: @application, round: @round, attributes: round_params)
      redirect_to @application, status: :see_other
    else
      render_page status: :unprocessable_content
    end
  end

  # The application page with the form for @round open.
  def render_page(**)
    load_application_page(@application)
    render('applications/show', **)
  end

  def round_params
    params.expect(interview_round: [ :position, :name, :scheduled_at, :interview_type, :outcome, :notes, :new_interviewer, { interviewer_ids: [] } ])
  end
end
