# Companies are private to each user (spec A9): every lookup goes through Current.user.
class CompaniesController < ApplicationController
  before_action :set_company, only: %i[show edit update destroy]

  def index
    @pagy, @companies = pagy(Current.user.companies.search(params[:q]).alphabetical)
  end

  def show
    @contacts = Current.user.contacts.where(company: @company).alphabetical
    @applications = Current.user.applications.where(company: @company).recent_activity
  end

  def new
    @company = Current.user.companies.new
  end

  def create
    @company = Current.user.companies.new(company_params)

    if @company.save
      redirect_to @company, notice: t('.created')
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @company.update(company_params)
      redirect_to @company, notice: t('.updated'), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @company.destroy!
    redirect_to companies_path, notice: t('.destroyed'), status: :see_other
  end

  private

  def set_company
    @company = Current.user.companies.find(params.expect(:id))
  end

  def company_params
    params.expect(company: %i[name website location company_type rating notes])
  end
end
