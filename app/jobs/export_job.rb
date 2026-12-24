# Makes the file of an Export. Runs in the language and time zone of the user who asked for it:
# Active Job passes both on.
class ExportJob < ApplicationJob
  WRITERS = { 'csv' => Exports::Csv, 'pdf' => Exports::Pdf }.freeze

  discard_on ActiveJob::DeserializationError # the export was deleted
  retry_on StandardError, attempts: 2, wait: 5.seconds do |job, error|
    job.arguments.first.failed!
    Rails.logger.error("Export failed: export=#{job.arguments.first.id} #{error.class}")
    Rails.error.report(error, handled: true)
  end

  def perform(export)
    return unless export.in_progress?

    export.processing!
    source = Exports::Source.new(export)
    content = WRITERS.fetch(export.format).call(source)
    export.file.attach(io: StringIO.new(content), filename: export.filename, content_type: Export::CONTENT_TYPES.fetch(export.format), identify: false)
    export.update!(status: 'done', row_count: source.count)
  end
end
