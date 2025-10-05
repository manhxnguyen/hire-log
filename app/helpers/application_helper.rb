module ApplicationHelper
  def status_badge_color(status)
    case status
    when 'saved' then 'neutral'
    when 'applied' then 'info'
    when 'interviewing' then 'warning'
    when 'offer' then 'success'
    when 'rejected' then 'error'
    when 'withdrawn' then 'ghost'
    else 'neutral'
    end
  end

  def flash_class(type)
    case type
    when 'notice' then 'alert-success'
    when 'alert' then 'alert-error'
    when 'warning' then 'alert-warning'
    else 'alert-info'
    end
  end

  def format_date(date)
    return 'N/A' unless date
    date.strftime('%b %d, %Y')
  end

  def format_datetime(datetime)
    return 'N/A' unless datetime
    datetime.strftime('%b %d, %Y at %I:%M %p')
  end
end
