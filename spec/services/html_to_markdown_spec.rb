RSpec.describe HtmlToMarkdown do
  def markdown(html) = described_class.call(html)

  it 'keeps the structure of a job description' do
    html = '<h2>You</h2><p>Know&nbsp;<strong>Ruby</strong></p><ul><li><p>Rails</p></li><li>SQL</li></ul><p><a href="https://acme.com/x">More</a></p>'

    expect(markdown(html)).to eq("## You\n\nKnow **Ruby**\n\n- Rails\n\n- SQL\n\n[More](https://acme.com/x)")
  end

  it 'drops scripts, images and unsafe links' do
    html = '<p>Hi<script>alert(1)</script><style>p{}</style><img src=x onerror=alert(2)> <a href="javascript:alert(3)">click</a></p>'

    expect(markdown(html)).to eq('Hi click')
  end

  it 'keeps markup that is only text harmless when shown' do
    shown = MarkdownRenderer.call(markdown('<p>&lt;script&gt;alert(1)&lt;/script&gt;</p>'))

    expect(shown).to include('&lt;script&gt;')
  end

  it 'reads HTML that was escaped twice, and plain text' do
    expect(markdown('&lt;p&gt;Hi &lt;b&gt;you&lt;/b&gt;&lt;/p&gt;')).to eq('Hi **you**')
    expect(markdown("Line 1\nLine 2")).to eq("Line 1\nLine 2")
  end

  it 'survives empty and hostile input' do
    expect(markdown(nil)).to be_nil
    expect(markdown('<p> </p>')).to be_nil
    expect(markdown('<div>' * 5000)).to be_nil
    expect(markdown('a' * 400_000).length).to eq(300_000)
  end
end
