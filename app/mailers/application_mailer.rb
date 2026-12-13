class ApplicationMailer < ActionMailer::Base
  default from: -> { ENV.fetch('MAILER_FROM', 'Hirelog <no-reply@hirelog.localhost>') }
  layout 'mailer'
end
