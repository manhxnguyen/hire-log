# Renders user Markdown (notes, later job descriptions) to safe HTML (spec A10, §6.1):
# 1. Commonmarker with raw HTML disabled (<script>, <img onerror> are dropped);
# 2. a strict tag/attribute allowlist (the sanitizer also removes javascript:/data: links);
# 3. every link opens in a new tab with rel="noopener noreferrer nofollow".
class MarkdownRenderer
  OPTIONS = {
    render: { unsafe: false, hardbreaks: true },
    extension: { autolink: true, strikethrough: true, table: true, tagfilter: true, tasklist: false }
  }.freeze
  ALLOWED_TAGS = %w[p br strong em del code pre blockquote ul ol li a h1 h2 h3 h4 h5 h6 hr table thead tbody tr th td].freeze
  ALLOWED_ATTRIBUTES = %w[href title].freeze
  LINK_REL = 'noopener noreferrer nofollow'

  def self.call(markdown) = new.call(markdown)

  def call(markdown)
    return ''.html_safe if markdown.blank?

    html = Commonmarker.to_html(markdown.to_s, options: OPTIONS)
    safe = Rails::HTML5::SafeListSanitizer.new.sanitize(html, tags: ALLOWED_TAGS, attributes: ALLOWED_ATTRIBUTES)
    harden_links(safe).html_safe # rubocop:disable Rails/OutputSafety -- sanitized above with a strict allowlist
  end

  private

  def harden_links(html)
    fragment = Nokogiri::HTML5.fragment(html)
    fragment.css('a').each do |link|
      link.remove_attribute('href') if link['href'].blank?
      link['rel'] = LINK_REL
      link['target'] = '_blank'
    end
    fragment.to_html
  end
end
