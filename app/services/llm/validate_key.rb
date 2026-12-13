module Llm
  # Checks a Claude API key by reading the model's metadata: authenticated, but costs no tokens.
  # Returns :valid, :invalid (rejected by Anthropic) or :unavailable (network/server problem).
  class ValidateKey
    TIMEOUT_SECONDS = 10

    def self.call(api_key) = new(api_key).call

    def initialize(api_key)
      @api_key = api_key
    end

    def call
      Llm.client(@api_key, max_retries: 1, timeout: TIMEOUT_SECONDS).models.retrieve(Llm::MODEL)
      :valid
    rescue Anthropic::Errors::AuthenticationError, Anthropic::Errors::PermissionDeniedError
      :invalid
    rescue Anthropic::Errors::Error => e
      Rails.logger.warn("[Llm::ValidateKey] #{e.class}") # class only: messages may echo request data
      :unavailable
    end
  end
end
