module Notifications
  class NotificationsController < ApplicationController
    def update
      notification = find_notification
      notification.mark_as_read!

      head :no_content
    end

    private

    def find_notification
      Notifications::Infrastructure::Persistence::NotificationRecord
        .where(account_id: [ workspace_for(:client).id, workspace_for(:pm).id ])
        .find(params[:id])
    end
  end
end

NotificationsController = Notifications::NotificationsController
