# The applications as a Kanban board, with the same filters as the table.
class KanbanController < ApplicationController
  def show
    @filter = Applications::Filter.from_params(Current.user, params)
    @board = Applications::Board.new(@filter, closed: params[:closed] == 'open')
    @no_applications = @board.empty? && Current.user.applications.none?
  end
end
