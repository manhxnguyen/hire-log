# Security checks for any page that shows user text (spec §6.1). Define `path`, and `record`
# whose name is name_payload and whose notes are notes_payload.
RSpec.shared_context 'with malicious user content' do
  let(:name_payload) { '<script>alert("name")</script>' }
  let(:notes_payload) do
    <<~MARKDOWN
      <script>alert("notes")</script> <img src=x onerror=alert(1)>
      [click](javascript:alert(2)) **bold**
    MARKDOWN
  end
end

RSpec.shared_examples 'a page that escapes user content' do
  it 'escapes the name and strips unsafe HTML and links from the notes' do
    record
    get path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('&lt;script&gt;alert(')
    expect(response.body).not_to include('<script>alert(')
    expect(response.body).not_to include('<img')
    expect(response.body).not_to include('href="javascript:')
  end
end
