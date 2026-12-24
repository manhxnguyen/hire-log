class Company < ApplicationRecord
  include UserOwned

  NAME_MAX_LENGTH = 200
  LOCATION_MAX_LENGTH = 200
  NOTES_MAX_LENGTH = 20_000
  RATINGS = (1..5)
  # Legal-form words ignored when matching names: "Acme, Inc." and "ACME" are the same company.
  NAME_SUFFIXES = %w[inc incorporated llc ltd limited corp corporation co company plc gmbh ag sa srl bv pte pty jsc].freeze

  # Applications can be found by the name of their company. Before the associations: deleting a
  # company takes its applications off it first.
  before_destroy -> { @application_ids = applications.ids }
  after_destroy_commit -> { ReindexApplicationsJob.perform_later(@application_ids) if @application_ids.any? }
  after_update_commit -> { ReindexApplicationsJob.perform_later(applications.ids) }, if: :saved_change_to_name?

  # Associations
  has_many :contacts, dependent: :nullify
  has_many :applications, dependent: :nullify

  # Enums
  enum :company_type, { direct: 'direct', staffing_agency: 'staffing_agency' }, validate: { allow_nil: true }

  # Normalizations
  normalizes :name, with: ->(name) { name.squish }
  normalizes :website, with: ->(url) { SafeUrlValidator.with_default_scheme(url) }
  normalizes :location, with: ->(location) { location.squish.presence }
  normalizes :notes, with: ->(notes) { notes.strip.presence }

  # Callbacks
  before_validation :assign_matching_keys

  # Validations
  validates :name, presence: true, length: { maximum: NAME_MAX_LENGTH }
  validates :website, safe_url: true
  validates :location, length: { maximum: LOCATION_MAX_LENGTH }
  validates :rating, numericality: { only_integer: true, in: RATINGS }, allow_nil: true
  validates :notes, length: { maximum: NOTES_MAX_LENGTH }
  validate :name_must_be_unique_for_user

  # Scopes
  scope :alphabetical, -> { order(:normalized_name) }
  scope :search, ->(query) { where('companies.name ILIKE ?', "%#{sanitize_sql_like(query.to_s.squish)}%") if query.present? }

  # Class methods

  # "  Acme, Inc. " → "acme". Falls back to the plain lowercase name when only suffixes are left.
  def self.normalize_name(name)
    words = name.to_s.downcase.unicode_normalize(:nfkc)
                .gsub(/[.'’]/, '') # "L.L.C." → "llc", "Macy's" → "macys"
                .gsub(/[[:punct:]&&[^&+#]]/, ' ').split
    kept = words.dup
    kept.pop while kept.size > 1 && NAME_SUFFIXES.include?(kept.last)
    kept.join(' ').presence || name.to_s.squish.downcase
  end

  # "https://www.Acme.com/jobs" → "acme.com"; nil when there is no usable host.
  def self.domain_from(url)
    host = URI.parse(url.to_s).host if url.present?
    host&.downcase&.delete_prefix('www.')&.presence
  rescue URI::Error
    nil
  end

  private

  def assign_matching_keys
    self.normalized_name = self.class.normalize_name(name)
    self.domain = self.class.domain_from(website)
  end

  def name_must_be_unique_for_user
    return if name.blank? || user_id.blank?

    taken = Company.where(user_id:, normalized_name:).where.not(id:).exists?
    errors.add(:name, :taken) if taken
  end
end
