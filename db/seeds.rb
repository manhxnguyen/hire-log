# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

puts "🌱 Seeding database..."

# Clear existing data
puts "Clearing existing data..."
InterviewRound.destroy_all
Application.destroy_all
Job.destroy_all
Company.destroy_all

# Create Companies
puts "Creating companies..."
companies = [
  Company.create!(
    name: "Google",
    website: "https://www.google.com/careers",
    location: "Mountain View, CA",
    company_type: "direct",
    rating: 5,
    notes: "Leading tech company, great benefits and work culture."
  ),
  Company.create!(
    name: "Microsoft",
    website: "https://careers.microsoft.com",
    location: "Redmond, WA",
    company_type: "direct",
    rating: 5,
    notes: "Excellent work-life balance, strong engineering culture."
  ),
  Company.create!(
    name: "Amazon",
    website: "https://www.amazon.jobs",
    location: "Seattle, WA",
    company_type: "direct",
    rating: 4,
    notes: "Fast-paced environment, great for learning."
  ),
  Company.create!(
    name: "TechStaff Solutions",
    website: "https://techstaff.com",
    location: "San Francisco, CA",
    company_type: "staffing_agency",
    rating: 3,
    notes: "Contract positions, various clients."
  )
]

puts "Created #{companies.count} companies"

# Create Jobs
puts "Creating jobs..."
jobs = []

# Google Jobs
jobs << Job.create!(
  company: companies[0],
  job_id: "GOOG-123456",
  job_title: "Senior Software Engineer",
  job_description: "We're looking for an experienced software engineer to join our team. You'll work on large-scale distributed systems.",
  jd_linkedin_link: "https://linkedin.com/jobs/google-swe",
  jd_official_link: "https://careers.google.com/jobs/123456",
  location_type: "hybrid",
  employment_type: "full_time",
  salary_min: 150000,
  salary_max: 200000,
  salary_currency: "USD",
  notes: "Great opportunity, focus on distributed systems."
)

jobs << Job.create!(
  company: companies[0],
  job_title: "Frontend Developer",
  job_description: "Join our frontend team to build amazing user experiences using React and modern web technologies.",
  location_type: "remote",
  employment_type: "full_time",
  salary_min: 120000,
  salary_max: 160000,
  salary_currency: "USD"
)

# Microsoft Jobs
jobs << Job.create!(
  company: companies[1],
  job_id: "MSFT-789",
  job_title: "Cloud Solutions Architect",
  job_description: "Design and implement cloud solutions using Azure. Work with enterprise clients.",
  jd_official_link: "https://careers.microsoft.com/us/en/job/789",
  location_type: "hybrid",
  employment_type: "full_time",
  salary_min: 140000,
  salary_max: 180000,
  salary_currency: "USD"
)

# Amazon Jobs
jobs << Job.create!(
  company: companies[2],
  job_title: "DevOps Engineer",
  job_description: "Build and maintain CI/CD pipelines, manage AWS infrastructure.",
  location_type: "onsite",
  employment_type: "full_time",
  salary_min: 130000,
  salary_max: 170000,
  salary_currency: "USD"
)

# Staffing Agency Jobs
jobs << Job.create!(
  company: companies[3],
  job_title: "Contract Full Stack Developer",
  job_description: "6-month contract position for a Fortune 500 client.",
  location_type: "remote",
  employment_type: "contract",
  salary_min: 80,
  salary_max: 100,
  salary_currency: "USD",
  notes: "Hourly rate, 6 months contract with potential extension"
)

puts "Created #{jobs.count} jobs"

# Create Applications
puts "Creating applications..."
applications = []

# Application 1: Google - In progress
app1 = Application.create!(
  job: jobs[0],
  status: "interviewing",
  applied_at: 2.weeks.ago,
  hr_name: "Sarah Johnson",
  hr_linkedin: "https://linkedin.com/in/sarah-johnson",
  asked_referral: true,
  referral_name: "John Doe",
  referral_linkedin: "https://linkedin.com/in/john-doe",
  notes: "Referral from John helped a lot. HR was very responsive."
)
applications << app1

# Add interview rounds for app1
InterviewRound.create!(
  application: app1,
  round_name: "Phone Screening",
  interview_date: 1.week.ago,
  interview_type: "phone_screening",
  interviewers: "Sarah Johnson",
  notes: "Discussed background and experience",
  feedback: "Went well, moved to next round"
)

InterviewRound.create!(
  application: app1,
  round_name: "Technical Interview",
  interview_date: 2.days.from_now,
  interview_type: "technical",
  interviewers: "Mike Chen, Lisa Wang",
  notes: "Prepare data structures and algorithms. Focus on system design."
)

# Application 2: Microsoft - Just applied
app2 = Application.create!(
  job: jobs[2],
  status: "applied",
  applied_at: 3.days.ago,
  hr_name: "Robert Smith",
  notes: "Looks like a great fit for my Azure experience"
)
applications << app2

# Application 3: Amazon - Saved for later
app3 = Application.create!(
  job: jobs[3],
  status: "saved",
  notes: "Interesting position, need to update resume first"
)
applications << app3

# Application 4: Google Frontend - Offer received
app4 = Application.create!(
  job: jobs[1],
  status: "offer",
  applied_at: 1.month.ago,
  hr_name: "Emily Chen",
  hr_linkedin: "https://linkedin.com/in/emily-chen",
  notes: "Received offer! Need to review compensation package."
)
applications << app4

InterviewRound.create!(
  application: app4,
  round_name: "Technical Screen",
  interview_date: 3.weeks.ago,
  interview_type: "technical",
  interviewers: "Tom Brown",
  feedback: "Strong React skills demonstrated"
)

InterviewRound.create!(
  application: app4,
  round_name: "Team Interview",
  interview_date: 2.weeks.ago,
  interview_type: "panel",
  interviewers: "Alice Cooper, Bob Dylan, Charlie Parker",
  feedback: "Team fit looks excellent"
)

InterviewRound.create!(
  application: app4,
  round_name: "Final Round",
  interview_date: 1.week.ago,
  interview_type: "final",
  interviewers: "David Manager",
  feedback: "Offer extended!"
)

# Application 5: Staffing Agency - Rejected
app5 = Application.create!(
  job: jobs[4],
  status: "rejected",
  applied_at: 2.months.ago,
  notes: "Not selected for this position"
)
applications << app5

puts "Created #{applications.count} applications"
puts "Created #{InterviewRound.count} interview rounds"

puts "✅ Seeding completed successfully!"
puts ""
puts "📊 Summary:"
puts "  - #{Company.count} companies"
puts "  - #{Job.count} jobs"
puts "  - #{Application.count} applications"
puts "  - #{InterviewRound.count} interview rounds"
puts ""
puts "🚀 You can now start the server with: bin/dev"
puts "   Visit: http://localhost:3000"

