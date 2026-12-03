module Fasp
  module Rms
    module V0
      class MediaController < Fasp::ApiController
        before_action :set_storage_request

        def show
          render json: media_response_object
        end

        def destroy
          return unless @storage_request

          delete_from_s3(@storage_request.media_file_id)

          if StorageRequest.where(media_file_id: @storage_request.media_file_id).count == 1
            StorageRequest.transaction do
              @storage_request.destroy!
              @storage_request.media_file.destroy!
              @storage_request.ap_object.destroy! if @storage_request.ap_object.media_urls.count == 1
            end
          else
            @storage_request.destroy!
          end
        end

        private

        def delete_from_s3(file_id)
          s3_client.delete_object(
            bucket: ENV.fetch("S3_BUCKET"),
            key: file_id.to_s
          )
        end

        def credentials
          @credentials ||= Aws::Credentials.new(ENV.fetch("AWS_ACCESS_KEY_ID"), ENV.fetch("AWS_SECRET_ACCESS_KEY"))
        end

        def s3_client
          @s3_client ||= Aws::S3::Client.new(
            region: ENV.fetch("AWS_REGION"),
            credentials: credentials,
          )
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
          @storage_request = StorageRequest.find(params[:id])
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
