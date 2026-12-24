# Applications are private to each user: every lookup goes through Current.user.
class ApplicationsController < ApplicationController
  include ApplicationPage

  before_action :set_application, only: %i[show edit update destroy]

  def index
    @filter = Applications::Filter.from_params(Current.user, params)
    @pagy, @applications = pagy(@filter.results.preload(:company))
    @no_applications = @pagy.count.zero? && Current.user.applications.none?
    @needs_import = @filter.extraction.present? || Current.user.applications.extraction_needs_review.exists?
  end

  def show
    load_application_page(@application)
  end

  def new
    # ?company_id= prefills the company (from the company page); ignored unless it is the user's.
    company = Current.user.companies.find_by(id: params[:company_id].to_s) if params[:company_id]
    @application = Current.user.applications.new(company_name: company&.name)
  end

  def create
    @application = Current.user.applications.new

    if Applications::Save.call(@application, application_params)
      redirect_to @application, notice: t('.created')
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    @application.company_name = Current.user.companies.find_by(id: @application.company_id)&.name
  end

  def update
    if Applications::Save.call(@application, application_params)
      redirect_to @application, notice: t('.updated'), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @application.destroy!
    redirect_to applications_path, notice: t('.destroyed'), status: :see_other
  end

  private

  def set_application
    @application = Current.user.applications.find(params.expect(:id))
  end

  def application_params
    params.expect(application: %i[
      title company_name status applied_at source source_url official_url linkedin_url location_type
      employment_type salary_min salary_max salary_currency salary_period asked_referral reached_out description notes
    ])
  end
end
