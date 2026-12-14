class PostHookService
  def reject(storage_request)
    @storage_request = storage_request

    path = "/fasp/rms/v0/hooks/reject"
    body = response_object_deleted_or_rejected(@storage_request.rejection_reason, @storage_request.rejection_reason_message)
    server_request = FaspBase::Request.new(@storage_request.fasp_base_server)
    server_request.post(path, body: body)

    # do we want to do things when the request could not be delivered?
    # if response.is_a?() # httpx success
    # end
  end

  def create(storage_request)
    @storage_request = storage_request

    path = "/fasp/rms/v0/hooks/reject"
    body = response_object_success
    server_request = FaspBase::Request.new(@storage_request.fasp_base_server)
    server_request.post(path, body: body)
  end

  def media_file = @storage_request.media_file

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
      activityPub: {
        id: @storage_request.ap_object.uri
      },
      originalURL: @storage_request.file_url,
      status: @storage_request.state
    }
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
