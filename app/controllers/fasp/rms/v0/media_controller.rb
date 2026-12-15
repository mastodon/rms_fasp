module Fasp
  module Rms
    module V0
      class MediaController < Fasp::ApiController
        before_action :set_storage_request

        def show
          render json: media_response_object
        end

        def destroy
          if @storage_request.media_file.storage_requests.one?
            StorageRequest.transaction do
              @storage_request.media_file.s3_object.delete
              @storage_request.destroy!
              @storage_request.media_file.destroy!
              @storage_request.ap_object.destroy! if @storage_request.ap_object.storage_requests.none?
            end
          else
            StorageRequest.transaction do
              @storage_request.destroy!
              @storage_request.ap_object.destroy! if @storage_request.ap_object.storage_requests.none?
            end
          end
        end

        private

        def media_response_object
          case @storage_request.state
          when "enqueued", "processing"
            @storage_request.shared_response_base
          when "ok"
            @storage_request.response_object_success
          when "rejected"
            @storage_request.response_object_rejected
          end
        end

        def set_storage_request
          @storage_request = StorageRequest.find_by!(id: params[:id], fasp_base_server_id: current_server.id)
        end

        def media_file = @storage_request.media_file
      end
    end
  end
end
