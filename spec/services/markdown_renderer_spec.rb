RSpec.describe MarkdownRenderer do
  def render(markdown) = described_class.call(markdown)

  it 'renders common Markdown' do
    html = render("# Title\n\n**bold** and `code`\nnext line\n\n- one\n- two")

    expect(html).to include('Title</h1>', '<strong>bold</strong>', '<code>code</code>', '<br>', '<li>one</li>')
    expect(html).to be_html_safe
  end

  it 'opens links in a new tab without leaking the page or passing ranking' do
    expect(render('[jobs](https://example.com)'))
      .to include('<a href="https://example.com" rel="noopener noreferrer nofollow" target="_blank">jobs</a>')
  end

  it 'removes raw HTML, event handlers and unsafe links' do
    html = render(<<~MARKDOWN)
      <script>alert(1)</script><img src=x onerror=alert(1)><iframe src="https://evil.example"></iframe>

      [a](javascript:alert(1)) [b](data:text/html;base64,PHNjcmlwdD4=) [c](JaVaScRiPt:alert(1)) ![i](https://evil.example/x.png)
    MARKDOWN

    expect(html).not_to match(/<(script|img|iframe)|onerror=|javascript:|data:/i)
  end

  it 'returns an empty string for blank input' do
    expect(render(nil)).to eq('')
  end
end
