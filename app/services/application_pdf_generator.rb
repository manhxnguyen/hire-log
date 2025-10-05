class ApplicationPdfGenerator
  def initialize(application)
    @application = application
    @job = application.job
    @company = @job.company
  end

  def generate
    Prawn::Document.new do |pdf|
      # Header
      pdf.text "Job Application Details", size: 24, style: :bold, align: :center
      pdf.move_down 20

      # Company Information
      pdf.text "Company Information", size: 16, style: :bold
      pdf.move_down 10

      company_data = [
        ["Company Name", @company.name],
        ["Website", @company.website || "N/A"],
        ["Location", @company.location || "N/A"],
        ["Type", @company.company_type&.humanize || "N/A"],
        ["Rating", @company.rating ? "#{@company.rating}/5" : "N/A"]
      ]

      pdf.table(company_data, width: pdf.bounds.width) do
        cells.borders = [:bottom]
        cells.border_width = 0.5
        cells.border_color = "CCCCCC"
        cells.padding = 8
        column(0).font_style = :bold
        column(0).width = 150
      end

      pdf.move_down 20

      # Job Information
      pdf.text "Job Information", size: 16, style: :bold
      pdf.move_down 10

      job_data = [
        ["Job Title", @job.job_title],
        ["Job ID", @job.job_id || "N/A"],
        ["Location Type", @job.human_readable_location_type || "N/A"],
        ["Employment Type", @job.human_readable_employment_type || "N/A"],
        ["Salary Range", @job.salary_range || "N/A"],
        ["JD LinkedIn", @job.jd_linkedin_link || "N/A"],
        ["JD Official", @job.jd_official_link || "N/A"]
      ]

      pdf.table(job_data, width: pdf.bounds.width) do
        cells.borders = [:bottom]
        cells.border_width = 0.5
        cells.border_color = "CCCCCC"
        cells.padding = 8
        column(0).font_style = :bold
        column(0).width = 150
      end

      if @job.job_description.present?
        pdf.move_down 10
        pdf.text "Job Description:", style: :bold
        pdf.move_down 5
        pdf.text @job.job_description
      end

      pdf.move_down 20

      # Application Information
      pdf.text "Application Information", size: 16, style: :bold
      pdf.move_down 10

      application_data = [
        ["Status", @application.human_readable_status],
        ["Applied Date", @application.applied_at&.strftime("%B %d, %Y") || "N/A"],
        ["Days Since Applied", @application.days_since_applied&.to_s || "N/A"],
        ["HR Name", @application.hr_name || "N/A"],
        ["HR LinkedIn", @application.hr_linkedin || "N/A"],
        ["Asked Referral", @application.asked_referral ? "Yes" : "No"],
        ["Referral Name", @application.referral_name || "N/A"],
        ["Referral LinkedIn", @application.referral_linkedin || "N/A"]
      ]

      pdf.table(application_data, width: pdf.bounds.width) do
        cells.borders = [:bottom]
        cells.border_width = 0.5
        cells.border_color = "CCCCCC"
        cells.padding = 8
        column(0).font_style = :bold
        column(0).width = 150
      end

      if @application.notes.present?
        pdf.move_down 10
        pdf.text "Notes:", style: :bold
        pdf.move_down 5
        pdf.text @application.notes
      end

      pdf.move_down 20

      # Interview Rounds
      if @application.interview_rounds.any?
        pdf.text "Interview Rounds", size: 16, style: :bold
        pdf.move_down 10

        @application.interview_rounds.chronological.each_with_index do |round, index|
          pdf.text "Round #{index + 1}: #{round.round_name}", style: :bold
          pdf.move_down 5

          round_data = [
            ["Date", round.formatted_date || "N/A"],
            ["Type", round.human_readable_type || "N/A"],
            ["Interviewers", round.interviewers || "N/A"]
          ]

          pdf.table(round_data, width: pdf.bounds.width) do
            cells.borders = [:bottom]
            cells.border_width = 0.5
            cells.border_color = "CCCCCC"
            cells.padding = 8
            column(0).font_style = :bold
            column(0).width = 150
          end

          if round.notes.present?
            pdf.move_down 5
            pdf.text "Notes:", style: :bold, size: 10
            pdf.text round.notes, size: 10
          end

          if round.feedback.present?
            pdf.move_down 5
            pdf.text "Feedback:", style: :bold, size: 10
            pdf.text round.feedback, size: 10
          end

          pdf.move_down 15
        end
      end

      # Footer
      pdf.move_down 20
      pdf.text "Generated on #{Time.current.strftime('%B %d, %Y at %I:%M %p')}",
               size: 10, align: :center, color: "666666"
    end
  end
end

