# Turns the HTML of a job description, as published by a job board, into the Markdown we store.
# No HTML is kept: scripts, images and unsafe links are dropped here, and MarkdownRenderer
# sanitizes again when it is shown (spec §6.1).
class HtmlToMarkdown
  MAX_INPUT = 300_000 # characters; far above any real job description
  REMOVED = 'script, style, noscript, template, iframe, object, svg, img, video, audio, form, input, button'

  def self.call(html) = new(html).call

  def initialize(html)
    @html = html.to_s.first(MAX_INPUT)
  end

  def call
    # Some sites escape the HTML once too often.
    html = @html.match?(/<[a-z]/i) ? @html : CGI.unescapeHTML(@html)
    text = html.match?(/<[a-z]/i) ? convert(html) : html
    text.gsub(HtmlToText::INVISIBLE, '').gsub(/[ \t]+$/, '').gsub(/\n{3,}/, "\n\n").strip.presence
  end

  private

  def convert(html)
    fragment = Nokogiri::HTML5.fragment(html)
    fragment.css(REMOVED).remove
    fragment.css('a').each { it.replace(it.children) unless SafeUrlValidator.safe?(it['href']) }
    ReverseMarkdown.convert(fragment.to_html.gsub('&nbsp;', ' '), unknown_tags: :bypass, github_flavored: true)
  rescue ArgumentError
    '' # nested or attributed far beyond any real page
  end
end
