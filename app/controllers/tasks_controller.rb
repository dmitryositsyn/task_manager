class TasksController < ApplicationController
  before_action :set_task, only: [:show, :edit, :update, :destroy, :complete, :reopen]

  def index
    @root_tasks = Task.where(parent_id: nil)
                      .where.not(status: :done)
                      .left_joins(:children)
                      .group('tasks.id')
                      .order('COUNT(children_tasks.id) ASC')
    set_list_vars
  end

  def completed
    @root_tasks = Task.where(parent_id: nil)
                      .where(status: :done)
                      .left_joins(:children)
                      .group('tasks.id')
                      .order('COUNT(children_tasks.id) ASC')
    set_list_vars
    render :index
  end

  def reopen
    @task.reopen_with_parents!
    redirect_to tasks_url, notice: "Task and its parents have been reopened."
  end

  def show
  end

  def new
    @task = Task.new
  end

  def create
    @task = Task.new(task_params)
    if @task.save
      redirect_to @task, notice: "Task was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @task.update(task_params)
      redirect_to @task, notice: "Task was successfully updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @task.destroy
    redirect_to tasks_url, notice: "Task was successfully destroyed."
  end

  def complete
    @task.complete_tree!
    redirect_to tasks_url, notice: "Task and all subtasks have been completed."
  end

  private

  def set_task
    @task = Task.find(params[:id])
  end

  def task_params
    params.require(:task).permit(:title, :description, :status, :priority, :progress, :parent_id, :notes)
  end

  def set_list_vars
    if action_name == 'completed'
      @title = "Completed Tasks"
      @link_text = "Show Active Tasks"
      @link_path = tasks_path
    else
      @title = "Active Tasks"
      @link_text = "Show Completed Tasks"
      @link_path = completed_tasks_path
    end
  end
end