module Ordering
  class CommentsController < ApplicationController
    before_action :load_project

    def create
      @comment = @project.comments.new(comment_params.except(:author_role))
      @comment.author = comment_author

      if @comment.save
        create_comment_notification!(@comment)
        redirect_to order_path(@project, anchor: "order-comments"), notice: "Comment posted."
      else
        @comments = @project.comments.chronological.includes(:author_account)
        render "ordering/orders/show", status: :unprocessable_content
      end
    end

    private

    def load_project
      @project = project_repository.find_for_show(params[:order_id])
    end

    def comment_params
      params.require(:comment).permit(:body, :author_role)
    end

    def comment_author
      comment_params[:author_role] == "pm" ? workspace_for(:pm) : workspace_for(:client)
    end

    def create_comment_notification!(comment)
      recipient = comment.author.pm? ? @project.owner : @project.participant
      sender_label = comment.author.pm? ? "PM" : "client"

      Notifications::Infrastructure::Persistence::NotificationRecord.create!(
        order_id: @project.id,
        account: recipient,
        kind: "comment_created",
        body: "New comment from #{sender_label} on #{@project.name.presence || 'Untitled order'}."
      )
    end

    def project_repository
      @project_repository ||= Fulfillment::Infrastructure::Persistence::Order::Repository.new
    end
  end
end

CommentsController = Ordering::CommentsController
