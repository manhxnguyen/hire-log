module Exports
  # A table of the applications, each followed by its interview rounds (spec §3.6).
  class Pdf
    FONTS = Rails.root.join('vendor/fonts/noto_sans') # covers Vietnamese; PDF's own fonts don't
    WIDTHS = [ 210, 130, 80, 75, 135, 75, 76 ].freeze # points; together just under the width of the page
    NOTES_LENGTH = 500 # a table row has to fit on one page
    GREY = '666666'

    # Returns the content of the file. `source`: an Exports::Source.
    def self.call(source) = new(source).call

    def initialize(source)
      @source = source
      @document = Prawn::Document.new(page_size: 'A4', page_layout: :landscape, margin: 30, compress: true, info: { Title: title })
    end

    def call
      @document.font_families.update('Noto Sans' => { normal: FONTS.join('NotoSans-Regular.ttf').to_s, bold: FONTS.join('NotoSans-Bold.ttf').to_s })
      @document.font('Noto Sans', size: 8)
      heading
      # One table per batch: a single one gets slow with many rows.
      applications = @source.each(preload: [ :company, { interview_rounds: :interviewers } ])
      applications.each_slice(Source::BATCH_SIZE).with_index { |batch, index| table(batch, header: index.zero?) }
      @document.number_pages('<page> / <total>', at: [ @document.bounds.right - 60, -10 ], width: 60, align: :right, size: 7)
      @document.render
    end

    private

    def heading
      @document.text(title, size: 16, style: :bold)
      @document.text(I18n.t('exports.pdf.created', time: I18n.l(Time.current, format: :long), count: @source.count), color: GREY)
      @source.summary.each { |label, value| @document.text(clean("#{label}: #{value}"), color: GREY) }
      @document.move_down(10)
    end

    def table(applications, header:)
      rows = [ columns ]
      rounds = []
      applications.each do |application|
        rows << row(application)
        application.interview_rounds.sort_by { [ it.position, it.id ] }.each do |round|
          rounds << rows.size
          rows << [ { content: round_text(round), colspan: WIDTHS.size } ]
        end
      end
      rows.shift && rounds.map! { it - 1 } unless header
      return if rows.empty?

      @document.table(rows, header:, column_widths: WIDTHS, cell_style: { borders: [ :top ], border_color: 'DDDDDD', padding: [ 4, 4, 5, 4 ] }) do |table|
        table.row(0).style(font_style: :bold, background_color: 'EEEEEE') if header
        rounds.each { |index| table.row(index).style(borders: [], padding: [ 0, 4, 5, 20 ], text_color: GREY) }
      end
    end

    def columns
      %i[title company status location_type salary applied_at last_activity_at].map { Application.human_attribute_name(it) }
    end

    def row(application)
      [ helpers.application_title(application), application.company&.name, helpers.enum_label(Application, :status, application.status),
        helpers.enum_label(Application, :location_type, application.location_type), helpers.salary_text(application),
        (I18n.l(application.applied_at) if application.applied_at), I18n.l(application.last_activity_at.to_date) ].map { clean(it) }
    end

    # "2. System design · Technical · December 24, 2026 10:00 · Passed · Interviewers: Ann, Bob"
    def round_text(round)
      people = round.interviewers.map(&:name).join(', ').presence
      details = [ round.name, helpers.enum_label(InterviewRound, :interview_type, round.interview_type),
                  (I18n.l(round.scheduled_at, format: :long) if round.scheduled_at), helpers.enum_label(InterviewRound, :outcome, round.outcome),
                  ("#{InterviewRound.human_attribute_name(:interviewers)}: #{people.truncate(NOTES_LENGTH)}" if people) ].compact.join(' · ')
      clean([ "#{round.position}. #{details}", round.notes&.squish&.truncate(NOTES_LENGTH) ].compact.join("\n"))
    end

    # Combined accents, which the font draws as one letter; no control characters.
    def clean(text) = text.to_s.unicode_normalize(:nfc).gsub(/[[:cntrl:]&&[^\n]]/, ' ')

    def title = I18n.t('exports.pdf.title')

    def helpers = ApplicationController.helpers
  end
end
