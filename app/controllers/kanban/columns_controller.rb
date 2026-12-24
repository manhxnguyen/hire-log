module Kanban
  # "Load more" in a column of the board: the next cards, in a Turbo Frame.
  class ColumnsController < ApplicationController
    MAX_PAGE = 1000

    def show
      key = params.expect(:id)
      raise ActiveRecord::RecordNotFound unless Applications::Board::COLUMNS.key?(key)

      @filter = Applications::Filter.from_params(Current.user, params)
      @page = params[:page].to_s.to_i.clamp(2, MAX_PAGE)
      @column = Applications::Board.new(@filter).column(key, page: @page)
    end
  end
end
