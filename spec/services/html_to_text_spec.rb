RSpec.describe HtmlToText do
  def text(html) = described_class.call(html)

  it 'keeps the words and nothing else' do
    html = <<~HTML
      <title>Title</title><style>p { color: red }</style>
      <nav>Menu</nav><!-- secret comment -->
      <p onclick="alert(1)" title="attribute">Hello <b>big</b>&nbsp;
         world &lt;3</p>
      <script>alert(2)</script><noscript>Enable it</noscript><iframe src="https://evil.example">frame</iframe>
      <svg><text>icon</text></svg><template>later</template><form><label>Email</label><input value="x"></form><footer>Legal</footer>
    HTML

    expect(text(html)).to eq('Hello big world <3')
  end

  it 'keeps headings, paragraphs and lists apart' do
    html = '<h1>Dev</h1><div>Acme<br>Hanoi</div><h2>You</h2><ul><li>Ruby</li><li><p>SQL</p></li></ul><table><tr><td>Pay</td><td>100</td></tr></table>'

    expect(text(html)).to eq("Dev\n\nAcme\nHanoi\n\nYou\n\n- Ruby\n\n- SQL\n\nPay 100")
  end

  it 'prefers the longest main part, unless it is too short to be the job' do
    job = 'We need a Rails engineer. ' * 30

    expect(text("<p>Around</p><article>Teaser</article><article>#{job}</article>")).to eq(job.strip)
    expect(text('<p>The job is here</p><main>Loading</main>')).to eq("The job is here\n\nLoading")
  end

  it 'keeps a page that is wrapped in one big form' do
    expect(text('<form><h1>Dev</h1><p>Job</p><input value="x"><button>Send</button></form>')).to eq("Dev\n\nJob")
  end

  it 'drops invisible characters' do
    expect(text("<p>a\u200Bb\u202Ec\u0007d&#8203;e</p>")).to eq('abcde')
  end

  it 'stays fast on a large hostile page' do
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    text('<li>a' * 100_000)

    expect(Process.clock_gettime(Process::CLOCK_MONOTONIC) - started).to be < 5
  end

  it 'survives empty, broken and hostile markup' do
    expect(text(nil)).to eq('')
    expect(text('<p>Unclosed <b>tag')).to eq('Unclosed tag')
    expect(text('<div>' * 5000)).to eq('')
    expect(text('&lt;script&gt;alert(1)&lt;/script&gt;')).to eq('<script>alert(1)</script>') # plain text, escaped when shown
  end
end
