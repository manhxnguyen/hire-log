require 'webmock/rspec'

# No real HTTP in tests; local requests are allowed for Capybara/Cuprite.
WebMock.disable_net_connect!(allow_localhost: true)

VCR.configure do |config|
  config.cassette_library_dir = Rails.root.join('spec/cassettes').to_s
  config.hook_into :webmock
  config.configure_rspec_metadata!
  config.ignore_localhost = true
  config.default_cassette_options = { record: :none }

  # Never record secrets into cassettes.
  config.filter_sensitive_data('<ANTHROPIC_API_KEY>') { ENV.fetch('ANTHROPIC_API_KEY', 'sk-ant-test') }
  config.before_record do |interaction|
    interaction.request.headers.delete('X-Api-Key')
    interaction.request.headers.delete('Authorization')
  end
end
