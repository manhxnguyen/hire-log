# Goes through the routes themselves, so a new page can't be forgotten.
RSpec.describe 'Access control' do
  # What guests need to sign in.
  PUBLIC_CONTROLLERS = %w[registrations sessions passwords omniauth_callbacks locales].freeze

  # [verb, path pattern, controller] of every route of the app.
  def self.app_routes
    Rails.application.routes.routes.filter_map do |route|
      controller = route.defaults[:controller]
      next if controller.nil? || route.internal || controller.start_with?('rails/', 'turbo/')

      [ route.verb.downcase, route.path.spec.to_s.delete_suffix('(.:format)'), controller ]
    end
  end

  private_routes = app_routes.reject { |_, _, controller| PUBLIC_CONTROLLERS.include?(controller) } << [ 'delete', '/session', 'sessions' ]

  it 'knows the routes' do
    expect(private_routes.size).to be > 40
  end

  private_routes.each do |verb, pattern, _|
    it "asks guests to sign in: #{verb.upcase} #{pattern}" do
      public_send(verb, pattern.gsub(/:\w+/, '1'))

      expect(response).to redirect_to(new_session_path)
    end
  end

  context "with another user's records" do
    let(:owner) { create(:user) }
    let(:application) { create(:application, user: owner, title: 'Theirs') }
    let(:ids) do
      { 'applications' => application.id, 'application_contacts' => create(:application_contact, application:).id,
        'interview_rounds' => create(:interview_round, application:).id, 'companies' => create(:company, user: owner).id,
        'contacts' => create(:contact, user: owner).id, 'exports' => create(:export, :done, user: owner).id }
    end

    before do
      ids
      sign_in create(:user)
    end

    # Kanban columns have names, not records.
    private_routes.select { |_, pattern, controller| pattern.include?(':') && controller != 'kanban/columns' }.each do |verb, pattern, controller|
      it "finds nothing: #{verb.upcase} #{pattern}" do
        path = pattern.sub(':application_id', application.id.to_s).sub(':id', ids[controller].to_s)
        params = { application: { title: 'Hacked', status: 'offer' }, company: { name: 'Hacked' }, contact: { name: 'Hacked' },
                   interview_round: { name: 'Hacked' }, application_contact: { role: 'hr', name: 'Hacked' }, text: 'Hacked' }

        expect { public_send(verb, path, params: (params unless verb == 'get')) }.not_to(change { row_counts.except('sessions') })

        expect(response).to have_http_status(:not_found)
        expect(Application.find(application.id)).to have_attributes(title: 'Theirs', status: 'wishlist')
      end
    end
  end
end
