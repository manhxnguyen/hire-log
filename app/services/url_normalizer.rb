# Reduces a job URL to a form that is the same for every link to that job, to find duplicates
# (spec A3). Only for comparing: the URL the user gave is what gets stored and opened.
# Returns nil for a URL that is not safe to use.
class UrlNormalizer
  TRACKING_PARAMS = %w[
    gh_src lever-source lever-source[] lever-origin ref refid trackingid trk trkinfo lipi
    fbclid gclid dclid msclkid mc_cid mc_eid igshid
  ].freeze
  LINKEDIN_JOB_PATH = %r{\A(?:/comm)?/jobs/view/(?:[^/]*-)?(\d+)/?\z}

  def self.call(url) = new(url).call

  def initialize(url)
    @uri = URI.parse(url) if SafeUrlValidator.safe?(url)
  end

  def call
    return unless @uri

    (linkedin_job || generic).first(SafeUrlValidator::MAX_LENGTH)
  end

  private

  def generic
    port = ":#{@uri.port}" unless @uri.port == @uri.default_port
    query = params.reject { |name, _| tracking?(name) }.map { |pair| pair.compact.join('=') }.sort.join('&')
    [ "https://#{host}#{port}#{@uri.path.chomp('/')}", query.presence ].compact.join('?') + route.to_s
  end

  # The same LinkedIn job has many addresses: with a title slug, on a country subdomain, or
  # selected in a list (?currentJobId=).
  def linkedin_job
    return unless host == 'linkedin.com' || host.end_with?('.linkedin.com')

    id = @uri.path[LINKEDIN_JOB_PATH, 1]
    id ||= params.to_h['currentJobId'].to_s[/\A\d+\z/] if @uri.path.start_with?('/jobs')
    "https://linkedin.com/jobs/view/#{id}" if id
  end

  def host = @uri.host.downcase.delete_prefix('www.')

  # Kept as written (still encoded), so odd encodings can't raise.
  def params = @uri.query.to_s.split('&').reject(&:empty?).map { it.split('=', 2) }

  def tracking?(name) = name.downcase.start_with?('utm_') || TRACKING_PARAMS.include?(name.downcase)

  # Fragments are dropped, except where a site uses them as its pages ("#/jobs/42", "#!/jobs/42").
  def route = ("##{@uri.fragment}" if @uri.fragment.to_s.match?(%r{\A!?/}))
end
