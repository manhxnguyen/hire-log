module Applications
  # Links an HR person or referrer to an application: one of the user's contacts, or a new one
  # created from a name (at the application's company). Returns the ApplicationContact; check
  # `persisted?`, and `errors` when it was not saved.
  class LinkContact
    def self.call(...) = new(...).call

    def initialize(user:, application:, role:, contact_id: nil, name: nil)
      @user = user
      @application = application
      @role = role
      @contact_id = contact_id
      @name = name
    end

    def call
      link = ApplicationContact.new(application: @application, role: @role)
      Application.transaction do
        link.contact = contact(link)
        raise ActiveRecord::Rollback unless link.errors.empty? && link.save

        @application.touch(:last_activity_at)
      end
      link
    end

    private

    # A picked contact wins over a typed name.
    def contact(link)
      return @user.contacts.find_by(id: @contact_id) if @contact_id.present?
      return if @name.blank? || !link.role.in?(ApplicationContact.roles.keys)

      contact = @user.contacts.create(name: @name, role: link.role, company_id: @application.company_id)
      contact.errors.each { link.errors.add(:base, it.full_message) }
      contact
    end
  end
end
