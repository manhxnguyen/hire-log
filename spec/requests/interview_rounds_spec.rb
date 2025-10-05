require 'rails_helper'

RSpec.describe "InterviewRounds", type: :request do
  describe "GET /new" do
    it "returns http success" do
      get "/interview_rounds/new"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /edit" do
    it "returns http success" do
      get "/interview_rounds/edit"
      expect(response).to have_http_status(:success)
    end
  end

end
