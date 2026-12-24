# Numbers about the user's applications and their next interviews.
class DashboardController < ApplicationController
  def show
    return render :welcome if Current.user.applications.none?

    # All time unless asked otherwise: offers often come later than the 30 days of the list.
    @filter = Applications::Filter.new(Current.user, { range: 'all', **params.permit(:range, :from, :to, :date_basis).to_h.symbolize_keys })
    @dashboard = Analytics::Dashboard.call(user: Current.user, filter: @filter)
  end
end
