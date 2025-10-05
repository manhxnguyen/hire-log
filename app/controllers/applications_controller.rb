class ApplicationsController < ApplicationController
  before_action :set_application, only: [:show, :edit, :update, :destroy, :update_status, :export_pdf]
  before_action :set_job, only: [:new, :create]

  def index
    @applications = Application.includes(:job, :company, :interview_rounds).order(applied_at: :desc)

    # Filter by parameters
    @applications = @applications.by_status(params[:status]) if params[:status].present?
    @applications = @applications.where(jobs: { company_id: params[:company_id] }) if params[:company_id].present?
  end

  def show
    @interview_rounds = @application.interview_rounds.chronological
  end

  def new
    @application = @job.applications.build
  end

  def create
    @application = @job.applications.build(application_params)

    if @application.save
      redirect_to @application, notice: 'Application was successfully created.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @application.update(application_params)
      redirect_to @application, notice: 'Application was successfully updated.'
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @application.destroy
    redirect_to applications_url, notice: 'Application was successfully deleted.'
  end

  def update_status
    if @application.update(status: params[:status])
      redirect_to @application, notice: 'Application status was successfully updated.'
    else
      redirect_to @application, alert: 'Failed to update application status.'
    end
  end

  def export_pdf
    pdf = ApplicationPdfGenerator.new(@application).generate

    send_data pdf.render,
              filename: "application_#{@application.id}_#{Date.current}.pdf",
              type: 'application/pdf',
              disposition: 'inline'
  end

  private

  def set_application
    @application = Application.find(params[:id])
  end

  def set_job
    @job = Job.find(params[:job_id])
  end

  def application_params
    params.require(:application).permit(
      :status, :hr_name, :hr_linkedin, :asked_referral,
      :referral_name, :referral_linkedin, :notes, :applied_at
    )
  end
end
