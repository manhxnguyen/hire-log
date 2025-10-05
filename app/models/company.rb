class Company < ApplicationRecord
  COMPANY_TYPES = %w[direct staffing_agency].freeze

  # Associations
  has_many :jobs, dependent: :destroy
  has_many :applications, through: :jobs

  # Validations
  validates :name, presence: true
  validates :company_type, inclusion: { in: COMPANY_TYPES }, allow_nil: true
  validates :rating, numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 5 }, allow_nil: true
  validates :website, format: { with: URI::DEFAULT_PARSER.make_regexp(%w[http https]), message: 'must be a valid URL' }, allow_nil: true

  # Scopes
  scope :direct, -> { where(company_type: 'direct') }
  scope :staffing_agency, -> { where(company_type: 'staffing_agency') }
  scope :by_rating, ->(rating) { where(rating: rating) }

  # Instance methods
  def job_count
    jobs.count
  end

  def active_applications_count
    applications.where.not(status: %w[rejected withdrawn]).count
  end

  def total_applications_count
    applications.count
  end
end
