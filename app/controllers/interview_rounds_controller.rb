class InterviewRoundsController < ApplicationController
  before_action :set_interview_round, only: [:edit, :update, :destroy]
  before_action :set_application, only: [:new, :create]

  def new
    @interview_round = @application.interview_rounds.build
  end

  def create
    @interview_round = @application.interview_rounds.build(interview_round_params)

    if @interview_round.save
      redirect_to @application, notice: 'Interview round was successfully created.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @interview_round.update(interview_round_params)
      redirect_to @interview_round.application, notice: 'Interview round was successfully updated.'
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    application = @interview_round.application
    @interview_round.destroy
    redirect_to application, notice: 'Interview round was successfully deleted.'
  end

  private

  def set_interview_round
    @interview_round = InterviewRound.find(params[:id])
  end

  def set_application
    @application = Application.find(params[:application_id])
  end

  def interview_round_params
    params.require(:interview_round).permit(
      :round_name, :interview_date, :interviewers,
      :interview_type, :notes, :feedback
    )
  end
end
