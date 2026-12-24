# Claude API integration. Every user brings their own key (spec §5).
module Llm
  # Claude Haiku 5.5: cheap and fast enough for job-page extraction (spec decision).
  MODEL = 'claude-haiku-5-5'
  API_BASE_URL = 'https://api.anthropic.com'

  # Client for one user's key. The base URL is fixed so ENV can never redirect requests
  # (and the key) to another host.
  def self.client(api_key, **)
    Anthropic::Client.new(api_key:, base_url: API_BASE_URL, **)
  end
end
