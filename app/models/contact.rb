class Contact < ApplicationRecord
  include UserOwned

  NAME_MAX_LENGTH = 200
  NOTES_MAX_LENGTH = 20_000

  # Associations
  belongs_to :company, optional: true
  has_many :application_contacts, dependent: :delete_all
  has_many :interview_round_contacts, dependent: :delete_all

  # Enums
  enum :role, { hr: 'hr', recruiter: 'recruiter', referrer: 'referrer', interviewer: 'interviewer', other: 'other' },
       default: :other, validate: true

  # Normalizations
  normalizes :name, with: ->(name) { name.squish }
  normalizes :email, with: ->(email) { email.strip.downcase.presence }
  normalizes :linkedin_url, with: ->(url) { SafeUrlValidator.with_default_scheme(url) }
  normalizes :notes, with: ->(notes) { notes.strip.presence }

  # Validations
  validates :name, presence: true, length: { maximum: NAME_MAX_LENGTH }
  validates :email, length: { maximum: User::EMAIL_MAX_LENGTH }, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_nil: true
  validates :linkedin_url, safe_url: { hosts: %w[linkedin.com] }
  validates :notes, length: { maximum: NOTES_MAX_LENGTH }
  validate :company_must_belong_to_user

  # Scopes
  scope :alphabetical, -> { order(:name, :id) }
  scope :search, lambda { |query|
    next all if query.blank?

    pattern = "%#{sanitize_sql_like(query.to_s.squish)}%"
    where('contacts.name ILIKE :pattern OR contacts.email ILIKE :pattern', pattern:)
  }

  private

  # A company id from the form must be one of the user's own companies (no IDOR).
  def company_must_belong_to_user
    return if company_id.blank?

    errors.add(:company_id, :invalid) unless Company.exists?(id: company_id, user_id:)
  end
end
