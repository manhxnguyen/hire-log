class DashboardController < ApplicationController
  def index
    @stats = {
      total_companies: Company.count,
      total_jobs: Job.count,
      total_applications: Application.count,
      active_applications: Application.active.count,
      upcoming_interviews: InterviewRound.upcoming.count
    }

    @applications_by_status = Application.group(:status).count

    @recent_applications = Application.includes(:job, :company)
                                     .order(created_at: :desc)
                                     .limit(10)

    @upcoming_interviews = InterviewRound.upcoming
                                        .includes(application: [:job, :company])
                                        .limit(5)

    @companies_with_most_applications = Company.joins(:applications)
                                               .select('companies.*, COUNT(applications.id) as applications_count')
                                               .group('companies.id')
                                               .order('applications_count DESC')
                                               .limit(5)
  end
end
