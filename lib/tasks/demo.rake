namespace :demo do
  desc 'Create a demo user with 1,000 applications, or start it over (development only)'
  task create: :environment do
    user = DemoData.create
    puts "#{Application.where(user_id: user.id).count} applications. Sign in as #{DemoData::EMAIL} with the password #{DemoData::PASSWORD}"
  end

  desc 'Delete the demo user with all its data'
  task delete: :environment do
    user = User.find_by(email_address: DemoData::EMAIL)
    AccountDestroyJob.perform_now(user.id) if user
    puts user ? 'Demo user deleted.' : 'There is no demo user.'
  end
end
