module InterviewRounds
  # Creates or updates a round together with its interviewers: the user's ticked contacts, plus
  # a new contact from a typed name (at the application's company). All or nothing: returns
  # whether it was saved, with the reasons in `round.errors`.
  class Save
    def self.call(...) = new(...).call

    def initialize(user:, application:, round:, attributes:)
      @user = user
      @application = application
      @round = round
      @attributes = attributes.to_h.symbolize_keys
    end

    def call
      picked_ids = @attributes.delete(:interviewer_ids)&.compact_blank&.uniq
      @round.picked_interviewer_ids = picked_ids.map(&:to_i) if picked_ids
      @round.assign_attributes(@attributes)

      InterviewRound.transaction do
        @round.save && save_interviewers(picked_ids) && @application.touch(:last_activity_at) or raise ActiveRecord::Rollback
        return true
      end
      false
    end

    private

    # Without `interviewer_ids` the current interviewers stay as they are.
    def save_interviewers(picked_ids)
      links = InterviewRoundContact.where(interview_round_id: @round.id)
      if picked_ids
        contact_ids = @user.contacts.where(id: picked_ids).ids
        return refuse(:interviewers, :invalid) if contact_ids.size != picked_ids.size

        links.where.not(contact_id: contact_ids).delete_all
        (contact_ids - links.pluck(:contact_id)).each { links.create!(contact_id: it) }
      end
      add_new_interviewer(links)
    end

    def add_new_interviewer(links)
      return true if @round.new_interviewer.blank?

      contact = @user.contacts.create(name: @round.new_interviewer, role: 'interviewer', company_id: @application.company_id)
      return links.create!(contact_id: contact.id) if contact.persisted?

      refuse(:new_interviewer, contact.errors.messages.values.flatten.to_sentence)
    end

    def refuse(attribute, error)
      @round.errors.add(attribute, error)
      false
    end
  end
end
