module Llm
  # The user's daily limit (spec A11: a day in their own time zone).
  class Quota
    # Counts a request before it is made and returns its LlmUsage, or nil when the limit is
    # reached. Locks the user, so jobs running at the same time can't go over the limit together.
    def self.reserve(user:, **attributes)
      User.transaction do
        user = User.lock.find(user.id)
        next if LlmUsage.today_for(user).counted.count >= user.llm_daily_limit

        LlmUsage.create!(user:, model: MODEL, **attributes)
      end
    end
  end
end
