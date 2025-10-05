# HireLog - Job Application Tracker

A comprehensive Ruby on Rails application to help you manage your job search process, track applications, and organize interview schedules.

## 🚀 Features

- **Company Management**: Track companies you're interested in with ratings, locations, and notes
- **Job Tracking**: Store job postings with descriptions, salary ranges, and links
- **Application Management**: Monitor your applications with status tracking (saved, applied, interviewing, offer, rejected, withdrawn)
- **Interview Rounds**: Schedule and track multiple interview rounds per application with notes and feedback
- **Search Functionality**: Elasticsearch-powered search to quickly find jobs
- **PDF Export**: Export application details to PDF for easy sharing
- **Responsive Design**: Fully responsive UI that works on mobile, tablet, and desktop
- **Dashboard**: Overview of your job search with statistics and upcoming interviews

## 📋 Tech Stack

- **Backend**: Ruby on Rails 8.0
- **Database**: PostgreSQL
- **Frontend**: Hotwire (Turbo + Stimulus)
- **Styling**: Tailwind CSS + DaisyUI
- **Search**: Elasticsearch
- **Testing**: RSpec + FactoryBot
- **PDF Generation**: Prawn

## 🛠️ Installation

### Prerequisites

- Ruby 3.x
- PostgreSQL
- Node.js
- Elasticsearch (optional, for search functionality)

### Setup

1. Clone the repository:
```bash
git clone <your-repo-url>
cd hire-log
```

2. Install dependencies:
```bash
bundle install
```

3. Setup database:
```bash
rails db:create
rails db:migrate
rails db:seed  # Load sample data
```

4. Start the development server:
```bash
bin/dev
```

5. Visit http://localhost:3000

## 📱 Responsive Design Features

The application is fully responsive with:
- **Mobile-first approach**: Optimized for small screens first
- **Adaptive layouts**: Grid layouts adjust from 1 column (mobile) to 2-3 columns (tablet/desktop)
- **Touch-friendly**: Buttons and interactive elements sized for touch screens
- **Responsive navigation**: Hamburger menu on mobile, full menu on desktop
- **Flexible cards**: Content cards stack vertically on mobile, display in grids on larger screens
- **Responsive tables**: Tables scroll horizontally on mobile, show all columns on desktop
- **Adaptive typography**: Font sizes scale with screen size (text-sm md:text-base lg:text-lg)
- **Hidden elements**: Non-essential elements hidden on mobile to reduce clutter

## 📊 Data Model

### Companies
- Store company information (name, website, location, type, rating)
- Track if company is direct or staffing agency
- One company can have many jobs

### Jobs
- Job postings from companies
- Contains job_id (company's internal ID), title, description
- Salary range (min, max, currency)
- Job links (LinkedIn, official site)
- Location type (remote, hybrid, onsite)
- Employment type (full-time, contract, contract-to-hire)
- One job can have multiple applications

### Applications
- Your applications for specific jobs
- Status tracking (saved, applied, interviewing, offer, rejected, withdrawn)
- HR contact information
- Referral tracking
- Applied date and notes
- One application can have multiple interview rounds

### Interview Rounds
- Interview schedule for each application
- Round name, date/time, interviewers
- Interview type (phone screening, technical, behavioral, etc.)
- Pre-interview notes and post-interview feedback

## 🎯 Usage

### Basic Workflow

1. **Add a Company**: Start by adding companies you're interested in
2. **Add Jobs**: For each company, add job postings you want to apply to
3. **Create Application**: When you apply, create an application record
4. **Track Status**: Update application status as you progress
5. **Schedule Interviews**: Add interview rounds with dates and notes
6. **Export**: Generate PDF reports of your applications

### Dashboard Features

- **Statistics Cards**: Quick overview of companies, jobs, applications, and interviews
- **Recent Applications**: See your latest applications at a glance
- **Upcoming Interviews**: Never miss an interview with upcoming schedule
- **Top Companies**: See which companies you've applied to most

## 🔍 Search

Use the search feature on the Jobs page to quickly find jobs by:
- Job title
- Company name
- Job description keywords

Filter jobs by:
- Location type (remote, hybrid, onsite)
- Employment type (full-time, contract, contract-to-hire)

## 📄 PDF Export

Export any application to PDF for:
- Sharing with mentors or career advisors
- Keeping offline records
- Printing for interviews

## 🧪 Testing

Run the test suite:
```bash
bundle exec rspec
```

## 🎨 Customization

### Changing Theme

Edit `app/views/layouts/application.html.erb` and change the `data-theme` attribute:
```html
<html data-theme="dark"> <!-- or "light", "cupcake", "corporate", etc. -->
```

Available DaisyUI themes: light, dark, cupcake, bumblebee, emerald, corporate, synthwave, retro, cyberpunk, valentine, halloween, garden, forest, aqua, lofi, pastel, fantasy, wireframe, black, luxury, dracula, cmyk, autumn, business, acid, lemonade, night, coffee, winter

## 📝 License

This project is open source and available under the MIT License.

## 🤝 Contributing

Contributions, issues, and feature requests are welcome!

## 👨‍💻 Development

### Project Structure

```
hire-log/
├── app/
│   ├── controllers/      # Request handlers
│   ├── models/           # Business logic and database models
│   ├── views/            # ERB templates
│   ├── helpers/          # View helpers
│   └── services/         # Service objects (e.g., PDF generation)
├── config/
│   ├── routes.rb         # Application routes
│   └── database.yml      # Database configuration
├── db/
│   ├── migrate/          # Database migrations
│   └── seeds.rb          # Sample data
└── spec/                 # RSpec tests
```

### Key Models

- `Company`: Represents a company
- `Job`: Job posting from a company
- `Application`: Your application for a job
- `InterviewRound`: Interview round for an application

### Routes

- Dashboard: `/` or `/dashboard`
- Companies: `/companies`
- Jobs: `/jobs`
- Applications: `/applications`
- Nested routes for creating jobs under companies, applications under jobs, etc.

## 🚧 Future Enhancements

- [ ] Email notifications for upcoming interviews
- [ ] Calendar integration (Google Calendar, Outlook)
- [ ] Application statistics and analytics
- [ ] Document attachments (resume, cover letter)
- [ ] Interview preparation checklist
- [ ] Salary negotiation calculator
- [ ] Company reviews integration
- [ ] Job board API integrations

## 📞 Support

If you have any questions or need help, please open an issue on GitHub.

---

Made with ❤️ for job seekers everywhere. Good luck with your job search! 🎉

