# Links a contact to an application as its HR person or referrer.
class ApplicationContact < ApplicationRecord
  # Associations
  belongs_to :application
  belongs_to :contact

  # Enums
  enum :role, { hr: 'hr', referrer: 'referrer' }, validate: true

  # Validations
  validates :contact_id, uniqueness: { scope: %i[application_id role] }
  validate :contact_must_belong_to_same_user

  private

  def contact_must_belong_to_same_user
    return if application.nil? || contact.nil?

    errors.add(:contact, :invalid) unless contact.user_id == application.user_id
  end
end
