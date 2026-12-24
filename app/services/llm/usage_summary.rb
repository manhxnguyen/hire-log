module Llm
  # What the user's key was used for in the last week, per day in their time zone (spec §3.7).
  class UsageSummary
    DAYS = 7
    Day = Data.define(:date, :requests, :input_tokens, :output_tokens)

    def initialize(user)
      @user = user
      @time_zone = user.time_zone_in_database # the form may hold an invalid one
    end

    # Requests that count towards the daily limit.
    def today = days.find { it.date == current_date }&.requests.to_i

    # Days with at least one request, newest first.
    def days
      @days ||= rows.group_by { |created_at, *| created_at.in_time_zone(@time_zone).to_date }.map do |date, requests|
        Day.new(date:, requests: requests.size, input_tokens: requests.sum { it[1] }, output_tokens: requests.sum { it[2] })
      end
    end

    private

    def current_date = Time.current.in_time_zone(@time_zone).to_date

    def rows
      since = (current_date - (DAYS - 1)).in_time_zone(@time_zone)
      LlmUsage.for_user(@user).counted.where(created_at: since..).order(created_at: :desc).pluck(:created_at, :input_tokens, :output_tokens)
    end
  end
end
