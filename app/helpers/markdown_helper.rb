module MarkdownHelper
  # Safe HTML for a user's Markdown; see MarkdownRenderer.
  def markdown(text)
    tag.div(MarkdownRenderer.call(text), class: 'markdown')
  end
end
