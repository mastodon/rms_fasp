module ResponseObjectConcern
  extend ActiveSupport::Concern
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

  def shared_response_base
    {
      id: @storage_request.id,
      activityPubId: @storage_request.ap_object.uri,
      originalURL: @storage_request.file_url,
      status: @storage_request.state
    }
  end

  def response_object_rejected
    shared_response_base.merge({
     reason: {
       code: @storage_request.rejection_reason,
       message: @storage_request.rejection_reason_message
     }
    })
  end

  def response_object_deleted_or_rejected(reason, message)
    shared_response_base.merge({
     reason: {
       code: reason,
       message: message
     }
    })
  end
end
