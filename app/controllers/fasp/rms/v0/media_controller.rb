module Fasp
  module Rms
    module V0
      class MediaController < Fasp::ApiController
        before_action :set_storage_request

        def show
          render json: media_response_object
        end

        def destroy
          if StorageRequest.where(media_file_id: @storage_request.media_file_id).count == 1
            StorageRequest.transaction do
              @storage_request.media_file.s3_object.delete
              @storage_request.destroy!
              @storage_request.media_file.destroy!
              if @storage_request.ap_object.media_urls.count == 1
                @storage_request.ap_object.destroy!
              else
                @storage_request.ap_object.media_urls.delete(@storage_request.file_url)
                @storage_request.ap_object.save
              end
            end
          elsif original_file_deleted?
            StorageRequest.transaction do
              storage_requests = StorageRequest.where(file_url: @storage_request.file_url)
              # the same medium could be uploaded to different urls and be deduplicated on sha512 match
              no_duplicates = StorageRequest.where(media_file_id: @storage_request.media_file_id).to_a == storage_requests.to_a
              @storage_request.media_file.s3_object.delete if no_duplicates
              storage_requests.map(&:destroy!)
              storage_requests.map(&:media_file).map(&:destroy!) if no_duplicates
              storage_requests.map(&:ap_object).each do |ap_object|
                if ap_object.media_urls.count == 1
                  ap_object.destroy!
                else
                  ap_object.media_urls.delete(@storage_request.file_url)
                  ap_object.save
                end
              end
            end
          else
            StorageRequest.transaction do
              @storage_request.destroy!
              if @storage_request.ap_object.media_urls.count == 1
                @storage_request.ap_object.destroy!
              else
                @storage_request.ap_object.media_urls.delete(@storage_request.file_url)
                @storage_request.ap_object.save
              end
            end
          end
        end

        private

        def original_file_deleted?
          request.headers["RMS-Delete-Reason"] == MediaFile::DELETION_REASONS[0]
        end

        def media_response_object
          case @storage_request.state
          when "enqueued", "processing"
            shared_response_base
          when "ok"
            response_object_success
          when "rejected"
            response_object_rejected
          end
        end

        def set_storage_request
          @storage_request = StorageRequest.find_by!(id: params[:id], fasp_base_server_id: current_server.id)
        end

        def media_file = @storage_request.media_file

        def shared_response_base
          {
            id: @storage_request.id,
            activityPub: {
              id: @storage_request.ap_object.uri
            },
            originalURL: @storage_request.file_url,
            status: @storage_request.state
          }
        end

        def response_object_success
          shared_response_base.merge({
            contentType: media_file.content_type,
            contentLength: media_file.file_size,
            contentDigest: media_file.sha512,
            metadata: {
              height: media_file.height,
              width: media_file.width
            },
            extension: Rack::Mime::MIME_TYPES.key(media_file.content_type),
            # TODO: define representations
            representations: []
          })
        end

        def response_object_rejected
          shared_response_base.merge({
           reason: {
             code: @storage_request.rejection_reason,
             message: @storage_request.rejection_reason_message
           }
          })
        end
      end
    end
  end
end
