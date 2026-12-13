class User < ApplicationRecord
  PASSWORD_MIN_LENGTH = 12
  EMAIL_MAX_LENGTH = 254

  has_secure_password

  # Associations
  has_many :sessions, dependent: :destroy
  has_many :identities, dependent: :destroy

  # Normalizations
  normalizes :email_address, with: ->(email) { email.strip.downcase }

  # Validations
  validates :email_address, presence: true,
                            length: { maximum: EMAIL_MAX_LENGTH },
                            format: { with: URI::MailTo::EMAIL_REGEXP },
                            uniqueness: true
  # has_secure_password already checks presence on create and the 72-byte bcrypt limit.
  validates :password, length: { minimum: PASSWORD_MIN_LENGTH }, allow_nil: true
end
