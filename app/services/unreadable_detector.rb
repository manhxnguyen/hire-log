# Decides whether a fetched page is something other than a readable job page (spec §3.2 step 7).
# Returns the reason code shown to the user (TracksExtraction::EXTRACTION_ERRORS), or nil.
class UnreadableDetector
  MIN_TEXT_LENGTH = 500
  # Longer pages are real content, even if they mention a captcha.
  MAX_WALL_LENGTH = 2000
  LOGIN_PATH = %r{/(authwall|login|log-in|signin|sign-in|checkpoint)(/|\z)}i
  BOT_WALL = /captcha|verify(ing)? (that )?you are (a )?human|are you a robot|not a robot|unusual traffic|access denied|checking your browser|cloudflare ray id/i
  JAVASCRIPT_WALL = /(enable|requires?|turn on|without) javascript|javascript (is|must be) (disabled|required|enabled)/i

  def self.call(...) = new(...).call

  # `url` is the address that was asked for, before redirects.
  def initialize(url:, response:, text:)
    @url = url
    @response = response
    @text = text
  end

  def call
    return 'not_found' if @response.status.in?([ 404, 410 ])
    return 'blocked' if !@response.success? || challenge? || sent_to_login?
    return if @text.length > MAX_WALL_LENGTH
    return 'blocked' if @text.match?(BOT_WALL)

    'needs_javascript' if @text.length < MIN_TEXT_LENGTH || @text.match?(JAVASCRIPT_WALL)
  end

  private

  def challenge? = @response.headers['cf-mitigated'] == 'challenge'

  def sent_to_login? = path(@response.url).match?(LOGIN_PATH) && !path(@url).match?(LOGIN_PATH)

  def path(url) = URI.parse(url).path
end
