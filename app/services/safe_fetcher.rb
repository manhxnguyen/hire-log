# Fetches a URL that a user gave us, or that a page redirected to, without letting it reach our
# own network (SSRF, spec §5 and §6.1). SsrfFilter resolves the host, refuses private, loopback,
# link-local and metadata addresses, and connects to the very address it checked, so a DNS change
# in between does not help an attacker.
#
# Returns a Response for any HTTP status. Raises SafeFetcher::Error (with a `reason` code) when
# there is nothing to read, or TemporaryError when trying again later may work.
class SafeFetcher
  HTML = %w[text/html application/xhtml+xml].freeze
  JSON = %w[application/json].freeze
  MAX_REDIRECTS = 3
  MAX_BYTES = 2.megabytes
  OPEN_TIMEOUT = 5
  READ_TIMEOUT = 10 # between two pieces of data
  TOTAL_TIMEOUT = 30 # per URL with its redirects, for servers that send a byte at a time
  HEADERS = { 'User-Agent' => 'Mozilla/5.0 (compatible; JobPageReader/1.0)', 'Accept-Language' => 'en' }.freeze
  HTTP_OPTIONS = { open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT, write_timeout: READ_TIMEOUT, max_retries: 0 }.freeze
  NETWORK_ERRORS = [
    SsrfFilter::UnresolvedHostname, Timeout::Error, SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError,
    Net::ProtocolError, Net::HTTPBadResponse, Net::HTTPHeaderSyntaxError, Zlib::Error, IPAddr::Error
  ].freeze

  class Error < StandardError
    attr_reader :reason

    def initialize(reason)
      @reason = reason
      super("page not read: #{reason}")
    end
  end

  class TemporaryError < Error
    def initialize(reason = 'unreachable') = super
  end

  # `url` is the final address, after redirects. `body` is valid UTF-8.
  Response = Data.define(:url, :status, :headers, :body) do
    def success? = status.between?(200, 299)
    def server_error? = status.between?(500, 599)
  end

  def self.call(...) = new(...).call

  # `types`: the media types the caller can read.
  def initialize(url, types: HTML + JSON)
    @url = url
    @types = types
  end

  def call
    Timeout.timeout(TOTAL_TIMEOUT) { follow_redirects }
  rescue SsrfFilter::Error => error
    raise TemporaryError if error.is_a?(SsrfFilter::UnresolvedHostname)

    raise Error, 'forbidden_address'
  rescue *NETWORK_ERRORS
    raise TemporaryError
  end

  private

  # Redirects are followed here rather than by SsrfFilter, which misreads some relative ones.
  # Every address goes through the same checks as the first.
  def follow_redirects
    url = @url
    (MAX_REDIRECTS + 1).times do
      raise Error, 'forbidden_address' unless SafeUrlValidator.safe?(url)

      response, body = get(url)
      return build_response(url, response, body) unless response.is_a?(Net::HTTPRedirection) && response['location']

      url = redirect_target(url, response['location'])
    end
    raise Error, 'blocked' # sites that send unknown visitors in circles
  end

  def get(url)
    body = nil
    response = SsrfFilter.get(url, headers: HEADERS.merge('Accept' => @types.join(', ')), http_options: HTTP_OPTIONS,
                                   max_redirects: 0, allow_unfollowed_redirects: true) { body = read(it) }
    [ response, body ]
  end

  # Always reads through the size limit (counted after decompression): Net::HTTP would otherwise
  # load whatever is left unread, however large.
  def read(response)
    raise Error, 'unsupported_type' if response.is_a?(Net::HTTPSuccess) && !response.content_type&.downcase.in?(@types)

    body = String.new(encoding: Encoding::BINARY)
    response.read_body do |chunk|
      body << chunk
      raise Error, 'too_large' if body.bytesize > MAX_BYTES
    end
    body
  end

  def redirect_target(url, location)
    escaped = location.b.gsub(/[^\x21-\x7E]/n) { format('%%%02X', it.ord) }
    URI.join(url, escaped).to_s
  rescue URI::Error
    raise Error, 'blocked'
  end

  def build_response(url, response, body)
    headers = response.each_header.to_h
    Response.new(url:, status: response.code.to_i, headers:, body: to_utf8(body, response.type_params['charset']))
  end

  def to_utf8(body, charset)
    charset ||= body[0, 1024][/<meta[^>]+charset=["']?\s*([\w-]+)/in, 1]
    encoding = find_encoding(charset)
    encoding ||= body.dup.force_encoding(Encoding::UTF_8).valid_encoding? ? Encoding::UTF_8 : Encoding::Windows_1252
    text = body.force_encoding(encoding)
    encoding == Encoding::UTF_8 ? text.scrub : text.encode(Encoding::UTF_8, invalid: :replace, undef: :replace)
  end

  # nil for names Ruby does not know or can't convert (e.g. windows-1258).
  def find_encoding(name)
    encoding = Encoding.find(name.to_s.delete(%("')))
    return encoding if encoding == Encoding::UTF_8

    Encoding::Converter.search_convpath(encoding, Encoding::UTF_8)
    encoding if encoding.ascii_compatible?
  rescue ArgumentError, Encoding::ConverterNotFoundError
    nil
  end
end
