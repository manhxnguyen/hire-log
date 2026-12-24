class User < ApplicationRecord
  PASSWORD_MIN_LENGTH = 12
  EMAIL_MAX_LENGTH = 254
  NAME_MAX_LENGTH = 100
  THEMES = %w[system light dark].freeze
  LLM_DAILY_LIMIT_RANGE = (0..1000)
  ANTHROPIC_API_KEY_FORMAT = /\Ask-ant-[A-Za-z0-9_-]{20,200}\z/
  TIME_ZONE_MAX_LENGTH = 64

  has_secure_password

  # Associations (delete_all: no callbacks on these, and it works with strict loading)
  has_many :sessions, dependent: :delete_all
  has_many :identities, dependent: :delete_all
  has_many :applications, dependent: :delete_all # their history, rounds and contact links cascade in the database
  has_many :contacts, dependent: :delete_all # before companies: contacts point at companies
  has_many :companies, dependent: :delete_all
  has_many :llm_usages, dependent: :delete_all
  has_many :exports, dependent: :destroy, strict_loading: false # loaded to delete their files too

  # Encryption (spec R5): the key is stored as ciphertext and filtered from logs.
  encrypts :anthropic_api_key

  # Normalizations
  normalizes :email_address, with: ->(email) { email.strip.downcase }
  normalizes :name, with: ->(name) { name.squish.presence }
  normalizes :locale, with: ->(locale) { locale.presence }
  normalizes :time_zone, with: ->(zone) { canonical_time_zone(zone) || zone }
  normalizes :anthropic_api_key, with: ->(key) { key.strip.presence }

  # Validations
  validates :email_address, presence: true,
                            length: { maximum: EMAIL_MAX_LENGTH },
                            format: { with: URI::MailTo::EMAIL_REGEXP },
                            uniqueness: true
  # has_secure_password already checks presence on create and the 72-byte bcrypt limit.
  validates :password, length: { minimum: PASSWORD_MIN_LENGTH }, allow_nil: true
  validates :name, length: { maximum: NAME_MAX_LENGTH }
  validates :locale, inclusion: { in: ->(_) { I18n.available_locales.map(&:to_s) } }, allow_nil: true
  validates :theme, inclusion: { in: THEMES }
  validate :time_zone_must_exist
  validates :llm_daily_limit, numericality: { only_integer: true, in: LLM_DAILY_LIMIT_RANGE }
  validates :anthropic_api_key, format: { with: ANTHROPIC_API_KEY_FORMAT }, allow_nil: true

  # Class methods

  # IANA identifier for a browser or Rails zone name ("Hanoi" → "Asia/Bangkok"), or nil.
  def self.canonical_time_zone(value)
    value = value.to_s
    return if value.blank? || value.length > TIME_ZONE_MAX_LENGTH

    ActiveSupport::TimeZone[value]&.tzinfo&.name
  end

  # Instance methods
  def display_name = name || email_address

  def anthropic_api_key? = anthropic_api_key_in_database.present?

  # Masked form for the UI, e.g. "sk-ant-…abcd". Only the saved key is ever shown.
  def anthropic_api_key_hint
    key = anthropic_api_key_in_database
    "sk-ant-…#{key.last(4)}" if key.present?
  end

  private

  def time_zone_must_exist
    errors.add(:time_zone, :inclusion) unless self.class.canonical_time_zone(time_zone)
  end
end
