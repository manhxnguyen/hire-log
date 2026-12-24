require 'capybara/cuprite'

# Not named :cuprite: Rails' `driven_by :cuprite` registers its own driver under that name
# and would silently replace these options.
Capybara.register_driver(:headless_chrome) do |app|
  Capybara::Cuprite::Driver.new(
    app,
    window_size: [ 1400, 900 ],
    process_timeout: ENV['CI'] ? 30 : 15, # cold Chrome start is slow on CI runners
    timeout: 10,
    headless: ENV['HEADLESS'] != 'false',
    browser_options: ENV['CI'] ? { 'no-sandbox' => nil } : {}
  )
end

Capybara.default_max_wait_time = 5
Capybara.disable_animation = true
Capybara.enable_aria_label = true # find controls by the name screen readers use

RSpec.configure do |config|
  config.before(:each, type: :system) do
    driven_by :rack_test
  end

  config.before(:each, :js, type: :system) do
    driven_by :headless_chrome
  end
end
