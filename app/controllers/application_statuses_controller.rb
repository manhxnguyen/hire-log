# Moves an application to another status (from its card on the board).
class ApplicationStatusesController < ApplicationController
  def update
    application = Current.user.applications.find(params.expect(:application_id))
    status = params.expect(application: [ :status ])[:status]

    if application.update(status:)
      message = { notice: t('.moved', title: helpers.application_title(application), status: helpers.enum_label(Application, :status, status)) }
    else
      message = { alert: application.errors.full_messages.to_sentence }
    end
    redirect_back_or_to kanban_path, allow_other_host: false, status: :see_other, **message
  end
end
