# Turns a fetched page into plain text (spec §6.1): no tags, attributes, scripts or comments ever
# reach the database or the LLM. Keeps line breaks and list dashes, so a job description stays
# readable.
#
# Walks the page once and never changes it: editing the tree takes minutes on a hostile 2 MB page.
class HtmlToText
  REMOVED = %w[script style noscript template iframe object svg nav footer input select textarea button].to_set.freeze
  BREAKS = {
    **%w[address article aside blockquote dd div dl dt fieldset figure header hr li main ol pre tr].index_with("\n"),
    **%w[h1 h2 h3 h4 h5 h6 p section table ul ol].index_with("\n\n"),
    **%w[td th].index_with(' ')
  }.freeze
  # A smaller "main" part is more likely a teaser or an empty shell than the job.
  MIN_MAIN_LENGTH = 500
  INVISIBLE = /[\p{Cf}[\p{Cc}&&[^\n]]]/

  def self.call(html) = new(html).call

  def initialize(html)
    @html = html.to_s
    @pieces = [] # the text, in order
    @length = 0
    @main_parts = [] # [length, range of pieces] of each main or article element
    @content_marks = 0 # headings and main parts seen so far
  end

  def call
    body = Nokogiri::HTML5.parse(@html).at_css('body')
    return '' unless body

    walk(body)
    main_text || clean(@pieces)
  rescue ArgumentError
    '' # nested or attributed far beyond any real page
  end

  private

  def main_text
    _, range = @main_parts.max_by(&:first)
    text = clean(@pieces[range]) if range
    text if text && text.length >= MIN_MAIN_LENGTH
  end

  def walk(parent)
    node = parent.child
    while node
      if node.text? || node.cdata?
        add(node.content.gsub(/[[:space:]]+/, ' ')) # line breaks in the source mean nothing in HTML
      elsif node.element?
        visit(node)
      end
      node = node.next
    end
  end

  def visit(element)
    name = element.name
    return if REMOVED.include?(name)
    return add("\n") if name == 'br'

    main = name.in?(%w[main article]) || element['role'] == 'main'
    @content_marks += 1 if main || name == 'h1'
    line_break = BREAKS[name]
    add(line_break) if line_break
    add('- ') if name == 'li'

    if main then walk_main(element)
    elsif name == 'form' then walk_form(element)
    else walk(element)
    end
    add(line_break) if line_break
  end

  def walk_main(element)
    first_piece = @pieces.size
    length = @length
    walk(element)
    @main_parts << [ @length - length, first_piece...@pieces.size ]
  end

  # Search and sign-up forms are noise, but some sites wrap the whole page in a form.
  def walk_form(element)
    first_piece = @pieces.size
    length = @length
    marks = @content_marks
    walk(element)
    return if @content_marks > marks

    @pieces.slice!(first_piece..)
    @length = length
  end

  def add(text)
    @pieces << text
    @length += text.length
  end

  def clean(pieces)
    lines = pieces.join.gsub(INVISIBLE, '').lines.map { it.squeeze(' ').strip }
    lines.join("\n").gsub(/^-\n+/, '- ').gsub(/\n{3,}/, "\n\n").strip
  end
end
