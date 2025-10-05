class Job < ApplicationRecord
  include Elasticsearch::Model
  include Elasticsearch::Model::Callbacks

  LOCATION_TYPES = %w[remote hybrid onsite].freeze
  EMPLOYMENT_TYPES = %w[contract contract_to_hire full_time].freeze
  SALARY_CURRENCIES = %w[USD VND EUR GBP].freeze

  # Associations
  belongs_to :company
  has_many :applications, dependent: :destroy
  has_many :interview_rounds, through: :applications

  # Validations
  validates :job_title, presence: true
  validates :location_type, inclusion: { in: LOCATION_TYPES }, allow_nil: true
  validates :employment_type, inclusion: { in: EMPLOYMENT_TYPES }, allow_nil: true
  validates :salary_currency, inclusion: { in: SALARY_CURRENCIES }, allow_nil: true
  validates :jd_linkedin_link, format: { with: URI::DEFAULT_PARSER.make_regexp(%w[http https]), message: 'must be a valid URL' }, allow_nil: true
  validates :jd_official_link, format: { with: URI::DEFAULT_PARSER.make_regexp(%w[http https]), message: 'must be a valid URL' }, allow_nil: true
  validate :salary_range_validity

  # Scopes
  scope :by_location_type, ->(type) { where(location_type: type) }
  scope :by_employment_type, ->(type) { where(employment_type: type) }
  scope :with_salary, -> { where.not(salary_min: nil).or(where.not(salary_max: nil)) }
  scope :recent, -> { order(created_at: :desc) }

  # Elasticsearch settings
  settings index: { number_of_shards: 1 } do
    mappings dynamic: 'false' do
      indexes :job_title, type: 'text', analyzer: 'english'
      indexes :job_description, type: 'text', analyzer: 'english'
      indexes :company_name, type: 'text', analyzer: 'english'
      indexes :location_type, type: 'keyword'
      indexes :employment_type, type: 'keyword'
      indexes :salary_min, type: 'float'
      indexes :salary_max, type: 'float'
      indexes :created_at, type: 'date'
    end
  end

  # Elasticsearch indexing
  def as_indexed_json(options = {})
    {
      job_title: job_title,
      job_description: job_description,
      company_name: company.name,
      location_type: location_type,
      employment_type: employment_type,
      salary_min: salary_min,
      salary_max: salary_max,
      created_at: created_at
    }
  end

  # Class methods
  def self.search_query(query)
    __elasticsearch__.search({
      query: {
        multi_match: {
          query: query,
          fields: ['job_title^3', 'company_name^2', 'job_description']
        }
      }
    })
  end

  # Instance methods
  def salary_range
    return nil unless salary_min.present? || salary_max.present?

    currency = salary_currency || 'USD'
    if salary_min.present? && salary_max.present?
      "#{format_currency(salary_min, currency)} - #{format_currency(salary_max, currency)}"
    elsif salary_min.present?
      "From #{format_currency(salary_min, currency)}"
    else
      "Up to #{format_currency(salary_max, currency)}"
    end
  end

  def applications_count
    applications.count
  end

  def active_applications_count
    applications.where.not(status: %w[rejected withdrawn]).count
  end

  def human_readable_location_type
    location_type&.titleize
  end

  def human_readable_employment_type
    employment_type&.humanize
  end

  private

  def salary_range_validity
    if salary_min.present? && salary_max.present? && salary_min > salary_max
      errors.add(:salary_min, 'cannot be greater than salary_max')
    end
  end

  def format_currency(amount, currency)
    case currency
    when 'USD'
      "$#{amount.to_i.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse}"
    when 'VND'
      "#{amount.to_i.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse}đ"
    when 'EUR'
      "€#{amount.to_i.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse}"
    when 'GBP'
      "£#{amount.to_i.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse}"
    else
      "#{currency} #{amount.to_i.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse}"
    end
  end
end
