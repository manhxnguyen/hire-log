module Settings
  # Saves the Claude settings. A new key is checked with Anthropic before it is stored;
  # a blank key field keeps the current key (the field is write-only).
  class UpdateAi
    def self.call(user, params) = new(user, params).call

    def initialize(user, params)
      @user = user
      @params = params
    end

    def call
      @user.assign_attributes(@params.compact_blank)
      return false unless @user.valid?
      return false if new_key? && !verify_key

      @user.save
    end

    private

    def new_key? = @user.will_save_change_to_anthropic_api_key? && @user.anthropic_api_key.present?

    def verify_key
      case Llm::ValidateKey.call(@user.anthropic_api_key)
      when :valid
        @user.api_key_validated_at = Time.current
        true
      when :invalid
        @user.errors.add(:anthropic_api_key, :rejected)
        false
      else
        @user.errors.add(:anthropic_api_key, :unverifiable)
        false
      end
    end
  end
end
