class TodosController < ApplicationController
  before_action :preload_todo, only: ['edit', 'update', 'destroy', 'toggle_highlight', 'toggle_done']
  
  def index
    @filter = params[:filter].presence_in(%w[all not_done done]) || 'not_done'
    scope = Todo.where(user_id: current_user).not_deleted
    scope = scope.not_done if @filter == 'not_done'
    scope = scope.done_tasks if @filter == 'done'
    # フィルタに関係なく更新日時の降順。ポータルのタスクガジェット（Portal#get_gadgets）は
    # 優先度・タイトル順で、意図的に異なる（docs/ARCHITECTURE.md 参照）
    @todos = scope.order(updated_at: :desc, id: :desc)
  end

  def new
    @todo = Todo.new(user: current_user, priority: current_user.preference.default_priority)
    render layout: !request.xhr?
  end

  def create
    @todo = Todo.new(todo_params)
    
    @todo.transaction do
      @todo.save!
    end

    render partial: 'todo', locals: { todo: @todo }
  end

  def edit
    render layout: !request.xhr?
  end

  def update
    @todo.attributes = todo_params

    @todo.transaction do
      @todo.save!
    end

    render partial: 'todo', locals: { todo: @todo }
  end

  def destroy
    @todo.transaction do
      @todo.destroy_logically!
    end
    
    redirect_to action: 'index'
  end

  def toggle_highlight
    @todo.transaction do
      @todo.update!(highlighted: !@todo.highlighted)
    end

    render partial: 'todo', locals: { todo: @todo }
  end

  def toggle_done
    @todo.transaction do
      @todo.update!(done: !@todo.done?)
    end

    render json: { done: @todo.done? }
  end

  def complete
    if params[:todo_id].present?
      Todo.transaction do
        params[:todo_id].each do |id|
          @todo = Todo.find(id)
          head :not_found and return unless @todo.updatable_by?(current_user)
          @todo.update!(done: true)
        end
      end
    end

    head :ok
  end

  private

  def preload_todo
    @todo = Todo.find(params[:id])

    unless @todo.readable_by?(current_user)
      head :not_found and return
    end
  end

  def todo_params
    ret = params.require(:todo).permit(:title, :priority)
    
    case action_name
    when 'create'
      ret = ret.merge(user_id: current_user.id)
    end
    
    ret
  end

end
