module AuthenticationHelpers
  module Request
    def sign_in(user, password: 'correct-horse-battery')
      post session_path, params: { email_address: user.email_address, password: }
    end
  end

  module System
    def sign_in(user, password: 'correct-horse-battery')
      visit new_session_path
      fill_in 'Email', with: user.email_address
      fill_in 'Password', with: password
      click_on 'Sign in'
      expect(page).to have_css('h1', text: 'Dashboard')
    end
  end
end

RSpec.configure do |config|
  config.include AuthenticationHelpers::Request, type: :request
  config.include AuthenticationHelpers::System, type: :system

  # Rails.cache backs controller `rate_limit`; start every example with fresh counters.
  config.before { Rails.cache.clear }
end
