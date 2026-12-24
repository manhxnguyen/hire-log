# Exports of the filtered list, and of all data from the settings. Files are only reachable through `download`, for their owner.
class ExportsController < ApplicationController
  rate_limit to: 10, within: 1.minute, only: :create, by: -> { Current.user.id },
             with: -> { redirect_back_or_to applications_path, allow_other_host: false, alert: t('exports.rate_limited') }

  before_action :set_export, only: %i[download destroy]

  def create
    export = Current.user.exports.new(format: params.expect(export: [ :format ])[:format])
    export.filters = export.format_full? ? { range: 'all' } : Applications::Filter.from_params(Current.user, params).to_params
    return head :unprocessable_content unless export.save

    ExportJob.perform_later(export)
    redirect_back_or_to applications_path, allow_other_host: false, status: :see_other
  end

  def download
    raise ActiveRecord::RecordNotFound unless @export.done? && @export.file.attached?

    send_data @export.file.download, filename: @export.filename, type: Export::CONTENT_TYPES.fetch(@export.format), disposition: 'attachment'
  end

  def destroy
    @export.remove!
    redirect_back_or_to applications_path, allow_other_host: false, status: :see_other
  end

  private

  def set_export
    @export = Current.user.exports.available.find(params.expect(:id))
  end
end
