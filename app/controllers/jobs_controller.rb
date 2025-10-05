class JobsController < ApplicationController
  before_action :set_job, only: [:show, :edit, :update, :destroy]
  before_action :set_company, only: [:new, :create]

  def index
    @jobs = Job.includes(:company, :applications).order(created_at: :desc)

    # Filter by parameters
    @jobs = @jobs.by_location_type(params[:location_type]) if params[:location_type].present?
    @jobs = @jobs.by_employment_type(params[:employment_type]) if params[:employment_type].present?
    @jobs = @jobs.where(company_id: params[:company_id]) if params[:company_id].present?
  end

  def show
    @applications = @job.applications.includes(:interview_rounds).order(created_at: :desc)
  end

  def new
    @job = @company.jobs.build
  end

  def create
    @job = @company.jobs.build(job_params)

    if @job.save
      redirect_to @job, notice: 'Job was successfully created.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @job.update(job_params)
      redirect_to @job, notice: 'Job was successfully updated.'
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @job.destroy
    redirect_to jobs_url, notice: 'Job was successfully deleted.'
  end

  def search
    if params[:q].present?
      begin
        @results = Job.search_query(params[:q])
        @jobs = @results.records.includes(:company, :applications)
      rescue Elasticsearch::Transport::Transport::Errors::NotFound
        # Elasticsearch index doesn't exist yet
        @jobs = Job.includes(:company, :applications)
                   .where("job_title ILIKE ? OR job_description ILIKE ?", "%#{params[:q]}%", "%#{params[:q]}%")
      end
    else
      @jobs = Job.includes(:company, :applications).order(created_at: :desc)
    end

    render :index
  end

  private

  def set_job
    @job = Job.find(params[:id])
  end

  def set_company
    @company = Company.find(params[:company_id])
  end

  def job_params
    params.require(:job).permit(
      :job_id, :job_title, :job_description, :jd_linkedin_link,
      :jd_official_link, :location_type, :employment_type,
      :salary_min, :salary_max, :salary_currency, :notes
    )
  end
end
