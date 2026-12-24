# Accepts only absolute http(s) URLs with a real host name (spec §6.1): no javascript:, data:,
# ftp:, credentials in the URL, or overly long values. Use on every URL attribute:
#   validates :website, safe_url: true
#   validates :linkedin_url, safe_url: { hosts: %w[linkedin.com] }
class SafeUrlValidator < ActiveModel::EachValidator
  MAX_LENGTH = 2048
  SCHEMES = %w[http https].freeze
  HOST_FORMAT = /\A(?=.{1,253}\z)([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z][a-z0-9-]{0,62}\z/i

  # "acme.com/jobs" → "https://acme.com/jobs", so people can type a URL without the scheme.
  # Anything else (including other schemes) is returned unchanged for the validator to judge.
  def self.with_default_scheme(value)
    value = value.to_s.strip
    return if value.empty?

    value.match?(%r{\A[a-z][a-z0-9+.-]*:}i) ? value : "https://#{value.delete_prefix('//')}"
  end

  def self.safe?(value, hosts: [])
    value = value.to_s
    return false if value.empty? || value.length > MAX_LENGTH || value.match?(/[\s\p{Cc}]/)

    uri = URI.parse(value)
    SCHEMES.include?(uri.scheme&.downcase) && uri.userinfo.nil? &&
      uri.host.to_s.match?(HOST_FORMAT) && allowed_host?(uri.host, hosts)
  rescue URI::Error
    false
  end

  def self.allowed_host?(host, hosts)
    hosts.empty? || hosts.any? { |allowed| host.casecmp?(allowed) || host.downcase.end_with?(".#{allowed}") }
  end
  private_class_method :allowed_host?

  def validate_each(record, attribute, value)
    return if value.blank?

    record.errors.add(attribute, :invalid_url) unless self.class.safe?(value, hosts: Array(options[:hosts]))
  end
end
