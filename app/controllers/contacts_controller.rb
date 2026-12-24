# Contacts are private to each user (spec A9): every lookup goes through Current.user.
class ContactsController < ApplicationController
  before_action :set_contact, only: %i[show edit update destroy]
  before_action :set_companies, only: %i[new create edit update]

  def index
    @pagy, @contacts = pagy(Current.user.contacts.includes(:company).search(params[:q]).alphabetical)
  end

  def show
    @company = Current.user.companies.find_by(id: @contact.company_id)
  end

  def new
    # ?company_id= preselects a company (from the company page); ignored unless it is the user's.
    @contact = Current.user.contacts.new(company: @companies.find { it.id.to_s == params[:company_id].to_s })
  end

  def create
    @contact = Current.user.contacts.new(contact_params)

    if @contact.save
      redirect_to @contact, notice: t('.created')
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @contact.update(contact_params)
      redirect_to @contact, notice: t('.updated'), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @contact.destroy!
    redirect_to contacts_path, notice: t('.destroyed'), status: :see_other
  end

  private

  def set_contact
    @contact = Current.user.contacts.find(params.expect(:id))
  end

  def set_companies
    @companies = Current.user.companies.alphabetical.select(:id, :name).to_a
  end

  def contact_params
    params.expect(contact: %i[name company_id role email linkedin_url notes])
  end
end
